program NamikoDesktop;

// RunRegression.ps1 installs this entry point only in a private build directory.
uses
  Winapi.Windows, System.Classes, System.SysUtils, System.IOUtils, System.SyncObjs,
  System.UITypes, Vcl.Forms, Vcl.Graphics, Vcl.Imaging.jpeg,
  CtrlForm, TCPClientWorker, HTTPWorker, JPEGUtils, LogForm, CfgForm,
  ImageViewForm, ImageMgrForm, MsgViewForm, HexieForm, DemoForm;

{$R *.res}

type
  TDelayedClient = class(TCPClientThread)
  protected
    procedure Execute; override;
  end;

var
  Ready, ReleaseClient: TEvent;

procedure TDelayedClient.Execute;
begin
  if (FHost = 'local') and (FPort = 12345) and (FActivity = 'test') then
    Ready.SetEvent;
  ReleaseClient.WaitFor(45000);
end;

procedure Check(Condition: Boolean; const Test: string);
begin
  if not Condition then raise Exception.Create(Test);
  TFile.AppendAllText(APP_DIR + 'audit.log', 'PASS ' + Test + sLineBreak);
end;

function HasLog(const Fragment: string): Boolean;
var
  I: Integer;
begin
  frmLog.LogUpdate(True);
  for I := 0 to frmLog.LogList.Items.Count - 1 do
    if Pos(Fragment, frmLog.LogList.Items[I].SubItems[2]) > 0 then Exit(True);
  Result := False;
end;

procedure TestWorkerShutdown;
var
  Tick: UInt64;
begin
  with frmControl do begin
    BtnFreezingClick(nil);
    btnEscAllClick(nil);
    Check(not IsWindowVisible(CCWnd) and (Pos('解除', btnEscAll.Caption) > 0), 'hide while frozen');
    btnEscAllClick(nil);
    Check(IsWindowVisible(CCWnd) and (Pos('紧急', btnEscAll.Caption) > 0), 'restore while frozen');

    TCPThread := TDelayedClient.Create('local:12345/test');
    Check(TCPThread.Suspended, 'TCP starts suspended');
    TCPThread.Start;
    Check(Ready.WaitFor(2000) = wrSignaled, 'TCP sees initialized fields');
    try
      // Keep the real 15 second timeout. Neither the UI nor the test needs a server.
      ButtonTerminateThreadClick(nil);
      Check(Assigned(TCPThread) and HasLog('等待线程超时 TDelayedClient'), 'timeout retains worker');
      Tick := GetTickCount64;
      TimerGeneralTimer(nil);
      Check((GetTickCount64 - Tick < 1000) and Assigned(TCPThread), 'timer never waits for TCP');
    finally
      ReleaseClient.SetEvent;
    end;
    Check(WaitForSingleObject(TCPThread.Handle, 2000) = WAIT_OBJECT_0, 'delayed client exited');
    TimerGeneralTimer(nil);
    Check(not Assigned(TCPThread) and not Assigned(RThread) and not Assigned(UThread)
      and not Assigned(DThread), 'timer reaps workers');

    RadioGroupModes.ItemIndex := 2;
    RadioGroupModesClick(nil);
    editNetTCP.Text := 'invalid';
    btnNetStartClick(nil);
    Check(Networking and Assigned(TCPThread) and
      (WaitForSingleObject(TCPThread.Handle, 2000) = WAIT_OBJECT_0) and
      not Assigned(TCPThread.FatalException), 'TCP button starts a new worker after timeout');
    ButtonTerminateThreadClick(nil);
  end;
end;

procedure TestSettings;
var
  Deadline: UInt64;
begin
  Check(ParseAlphaColor(' Green ', 0) = TAlphaColors.Green, 'plain color name');
  Check(ParseAlphaColor('claBlue', 0) = TAlphaColors.Blue, 'alpha color name');
  Check(ParseAlphaColor('clRed', 0) = $FFFF0000, 'legacy red channel');
  Check(ParseAlphaColor('clBtnFace', 0) = ColorToAlphaColor(clBtnFace, 255), 'VCL system color');
  Check(ParseAlphaColor('#70112233', 0) = $70112233, 'ARGB preserves alpha');
  Check((ParseAlphaColor('xBadHex', 7) = 7) and (ParseAlphaColor('', 7) = 7)
    and (ParseAlphaColor('4294967296', 7) = 7), 'bad or oversized colors fall back');

  // Only the disposable executable directory contains this INI.
  TFile.WriteAllText(APP_DIR + 'Settings.ini',
    '[NetComment]'#13#10'FontSize=0'#13#10'FontColor=clGreen'#13#10 +
    '[OfficialComment]'#13#10'FontSize=999'#13#10'FontColor=clBlue'#13#10 +
    '[Title]'#13#10'FontSize=-1'#13#10'FontColor=bad-title'#13#10 +
    '[Display]'#13#10'BorderColor=bad-border'#13#10, TEncoding.ASCII);
  frmConfig.Initialize;
  with frmControl do begin
    LoadSetting;
    Check((NetDefaultFontColor = $FF008000) and (OfficialFontColor = $FF0000FF)
      and (MTitleFontColor = $FFFF0000) and HasLog('bad-title'), 'legacy and invalid INI colors');
    Check((NetDefaultFontSize = 8) and (OfficialFontSize = 256) and (MTitleFontSize = 8),
      'invalid INI sizes');
    cobNetCFontSize.Text := '999';
    cobNetCFontSizeChange(nil);
    cobOfficialCFontSize.Text := '0';
    cobOfficialCFontSizeChange(nil);
    Check((NetDefaultFontSize = 256) and (OfficialFontSize = 8), 'combo box size limits');

    MTitleText := 'Test';
    MTitleFontSize := 0;
    ButtonStartThreadsClick(nil);
    Deadline := GetTickCount64 + 3000;
    while (RThread.FramesCount = 0) and (GetTickCount64 < Deadline) do CheckSynchronize(10);
    Check(HasLog('bad-border'), 'invalid border logged at startup');
    Check((RThread.FramesCount > 0) and not HasLog('标题绘制失败'), 'GDI+ zero size guard');
    ButtonTerminateThreadClick(nil);
  end;
end;

procedure TestJPEG;
var
  Bitmap: TBitmap;
  JPEG: TJPEGImage;
  Buffer: TBytesStream;
  Data, Padded, Embedded: TBytes;
  W, H: Word;
  Size: Int64;
begin
  Bitmap := TBitmap.Create;
  JPEG := TJPEGImage.Create;
  Buffer := TBytesStream.Create;
  try
    Bitmap.SetSize(13, 7);
    JPEG.Assign(Bitmap);
    JPEG.SaveToStream(Buffer);
    Data := Copy(Buffer.Bytes, 0, Buffer.Size);
    Check(JPEGDimensions(Data, W, H) and (W = 13) and (H = 7), 'normal JPEG');
    Padded := Data + TBytes.Create(0, 0, $58, $4D, $50, 0);
    Check(JPEGDimensions(Padded, W, H), 'JPEG with padding and metadata');
    TFile.WriteAllBytes(APP_DIR + 'padded.jpg', Padded);
    Check(JPEGDimensions(APP_DIR + 'padded.jpg', Size, W, H) and (Size = Length(Padded))
      and LoadJPEGPictureFile(Bitmap, APP_DIR + 'padded.jpg'), 'reload and decode padded JPEG');
    Embedded := TBytes.Create($FF, $D8, $FF, $E1, 0, 6, $FF, $D8, $FF, $D9)
      + Copy(Data, 2, Length(Data) - 2);
    Check(JPEGDimensions(Embedded, W, H) and (W = 13) and (H = 7), 'skip APP thumbnail');
    SetLength(Embedded, Length(Embedded) - 2);
    Check(not JPEGDimensions(Embedded, W, H), 'thumbnail EOI cannot end the main scan');
    SetLength(Data, Length(Data) - 2);
    Check(not JPEGDimensions(Data, W, H), 'missing EOI');
    Padded[0] := 0;
    Check(not JPEGDimensions(Padded, W, H), 'missing SOI');
    Check(not JPEGDimensions(TBytes.Create($FF, $D8, $FF, $D9), W, H), 'markers without image');
  finally
    Buffer.Free;
    JPEG.Free;
    Bitmap.Free;
  end;
end;

procedure TestStream;
const
  Limit = 8193;
var
  Stream: TStream;
  Data: TBytes;
  Rejected: Boolean;
begin
  SetLength(Data, Limit);
  Stream := TBoundedStream.Create(Limit);
  try
    Stream.WriteBuffer(Data[0], Longint(Limit - 1));
    Stream.WriteBuffer(Data[0], NativeInt(1));
    Check(Stream.Size = Limit, 'exact unaligned limit');
    Rejected := False;
    try
      Stream.Write(Data[0], Longint(1));
    except
      on EStreamError do Rejected := True;
    end;
    Check(Rejected and (Stream.Size = Limit) and (Stream.Position = Limit),
      'reject one extra byte within rounded capacity');
    Stream.Position := Limit - 1;
    Check(Stream.Write(Data[0], NativeInt(1)) = 1, 'allow overwrite at limit');
    Rejected := False;
    try
      Stream.Size := Limit + 1;
    except
      on EStreamError do Rejected := True;
    end;
    Check(Rejected and (Stream.Size = Limit), 'reject oversized SetSize');
    Stream.Position := High(Int64);
    Rejected := False;
    try
      Stream.Write(Data[0], NativeInt(1));
    except
      on EStreamError do Rejected := True;
    end;
    Check(Rejected, 'position plus count cannot overflow');
  finally
    Stream.Free;
  end;
end;

begin
  if (ParamStr(1) <> '--isolated') or FileExists(APP_DIR + 'Settings.ini') then Halt(2);
  try
    TestStream;
    TestJPEG;
    Application.Initialize;
    Application.CreateForm(TfrmLog, frmLog);
    Application.CreateForm(TfrmConfig, frmConfig);
    Application.CreateForm(TfrmImage, frmImage);
    Application.CreateForm(TfrmImageManager, frmImageManager);
    Application.CreateForm(TfrmMessages, frmMessages);
    Application.CreateForm(TfrmWordList, frmWordList);
    Application.CreateForm(TfrmDemo, frmDemo);
    Application.CreateForm(TfrmControl, frmControl);
    Ready := TEvent.Create(nil, True, False, '');
    ReleaseClient := TEvent.Create(nil, True, False, '');
    try
      frmControl.TimerGeneral.Enabled := False;
      Check(frmControl.SysReady and (frmControl.NetDefaultFontColor = $FF008000)
        and (frmControl.OfficialFontColor = $FF0000FF) and (frmControl.MTitleFontColor = $FFFF0000),
        'clean startup with default ARGB colors');
      TestWorkerShutdown;
      TestSettings;
    finally
      ReleaseClient.SetEvent;
      FreeAndNil(frmControl);
      ReleaseClient.Free;
      Ready.Free;
    end;
    TFile.AppendAllText(APP_DIR + 'audit.log', 'DONE' + sLineBreak);
  except
    on E: Exception do begin
      TFile.AppendAllText(APP_DIR + 'audit.log', 'FAIL ' + E.ClassName + ' ' + E.Message + sLineBreak);
      ExitCode := 1;
    end;
  end;
end.
