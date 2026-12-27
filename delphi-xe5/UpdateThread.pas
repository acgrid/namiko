unit UpdateThread;

interface

uses
  System.Classes, Winapi.Windows, System.SysUtils, System.Types, System.Diagnostics,
  System.Math, NamikoTypes, LogForm, CfgForm;

type
  TUpdateThread = class(TThread)
    MEscape: Boolean;
    constructor Create(Handle: HWND; CCRect: TRect; var Queue: TRenderUnitQueue);
  protected
    FHandle: HWND;
    FRect: TRect;
    FQueue: TRenderUnitQueue;
    FRefFPS, FCriticalInterval, FMinInterval, FMaxInterval: Integer;
    FStopwatch, FSleepwatch: TStopwatch;
    FSCount, FSElaspedMS, FWOverFPS, FWOverMin, FWOverMax: Int64;
    procedure Execute; override;
    procedure AccurateSleep(Millisecond: Cardinal);
    procedure ReportLog(Info: string; Level: TLogType = logInfo);
  public
    property SCount: Int64 read FSCount;
    property SElaspedMS: Int64 read FSElaspedMS;
    property WOverFPS: Int64 read FWOverFPS;
    property WOverMin: Int64 read FWOverMin;
    property WOverMax: Int64 read FWOverMax;
  end;

implementation

uses
  CtrlForm;

constructor TUpdateThread.Create(Handle: HWND; CCRect: TRect; var Queue: TRenderUnitQueue);
begin
  inherited Create(True);
  FHandle := Handle;
  FRect := CCRect;
  MEscape := False;
  if not Assigned(Queue) then raise Exception.Create('Render unit queue is not initialized.');
  FQueue := Queue;
  with frmConfig do begin
    FRefFPS := EnsureRange(IntegerItems['Display.ReferenceFPS'], 1, 1000);
    FMinInterval := EnsureRange(IntegerItems['Display.MinInterval'], 1, 1000);
    FMaxInterval := EnsureRange(IntegerItems['Display.MaxInterval'], FMinInterval, 1000);
  end;
  FCriticalInterval := 1000 div FRefFPS;
  ReportLog(Format('帧间隔 %u ms',[FCriticalInterval]));
  FStopwatch := TStopwatch.Create;
  if FStopwatch.IsHighResolution then ReportLog(Format('支持高精度计时，精度：%u',[FStopwatch.Frequency]));
  FSleepwatch := TStopwatch.Create;
  FSCount := 0;
  FSElaspedMS := 0;
  FWOverFPS := 0;
  FWOverMin := 0;
  FWOverMax := 0;
end;

procedure TUpdateThread.Execute;
var
  CurrentRenderUnit: TRenderUnit;
  Elapsed, Delay: Integer;
  Alpha: Byte;
begin
  NameThreadForDebugging('Update');
  while not Terminated do begin
    UpdateS.Acquire;
    if Terminated then Exit;
    UpdateQueueMutex.Acquire;
    try
      if FQueue.Count = 0 then Continue;
      CurrentRenderUnit := FQueue.Dequeue;
    finally
      UpdateQueueMutex.Release;
    end;
    try
      RenderSpaceS.Release;
      UpdateLockEvent.WaitFor;
      if Terminated then Exit;
      FStopwatch := TStopwatch.StartNew;
      GraphicSharedMutex.Acquire;
      try
        if MEscape then Alpha := 0 else Alpha := 255;
      finally
        GraphicSharedMutex.Release;
      end;
      try
        CurrentRenderUnit.Present(FHandle, FRect, Alpha);
      except
        on E: Exception do ReportLog(E.Message, logError);
      end;
    finally
      CurrentRenderUnit.Release;
    end;
    Inc(FSCount);
    Elapsed := FStopwatch.ElapsedMilliseconds;
    Delay := FCriticalInterval - Elapsed;
    if Delay <= 0 then
      Inc(FWOverFPS)
    else begin
      if Delay < FMinInterval then Inc(FWOverMin);
      if Delay > FMaxInterval then Inc(FWOverMax);
      AccurateSleep(EnsureRange(Delay, FMinInterval, FMaxInterval));
    end;
    Inc(FSElaspedMS, FStopwatch.ElapsedMilliseconds);
  end;
end;

procedure TUpdateThread.AccurateSleep(Millisecond: Cardinal);
begin
  try
    repeat
      FSleepwatch.Start;
      Sleep(1);
      FSleepwatch.Stop;
    until Terminated or (FSleepwatch.ElapsedMilliseconds >= Millisecond);
  finally
    FSleepwatch.Stop;
    FSleepwatch.Reset;
  end;
end;

procedure TUpdateThread.ReportLog(Info: string; Level: TLogType = logInfo);
begin
  frmLog.LogAdd(Info, '更新', Level);
end;

end.
