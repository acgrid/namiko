unit RenderThread;

interface

uses
  System.Classes, System.Types, System.SysUtils, System.UITypes, System.UIConsts,
  IGDIPlusEmbedded, Winapi.Windows, System.Generics.Collections, System.Diagnostics,
  System.Math, NamikoTypes;

type
  TCommentUnit = class
    Left, Top: Integer;
    Bitmap: GpBitmap;
    destructor Destroy; override;
  end;
  TCommentUnits = TObjectDictionary<Integer, TCommentUnit>;

  TRenderThread = class(TThread)
  private
    FCounter, FRenderMS, FOverheadMS, FScreenFull, FMaxBufferCount: Int64;
    FWidth, FHeight, FOverlayLimit, FRefInterval, FMaxMovement: Integer;
    FHeightZoom: Single;
    FUpdateQueue: TRenderUnitQueue;
    FRenderList: TLiveCommentCollection;
    FRenderBuffer: TCommentUnits;
    FPStringFormat: GpStringFormat;
    FPPath: GpPath;
    FPPen: GpPen;
    FTitleBitmap, FLogoBitmap: GpBitmap;
    FLogoWidth, FLogoHeight: Integer;
    FLogoFileName: string;
    FLogoAlign, FLogoLeft, FLogoTop: Integer;
    procedure Calculate(Item: TLiveComment);
    function ConflictTest(Item: TLiveComment; FromPos, ToPos, Layer: Integer): Boolean;
    procedure RequestChannel(Item: TLiveComment);
    procedure Update(Item: TLiveComment);
    procedure Remove(Item: TLiveComment);
    procedure ClearLiveComments;
    procedure DoUpdatePool;
    procedure DoDrawHDC(Bits: Pointer);
    function BuildTextPath(const Text: string; const Style: TCommentFormat): TRect;
    function GetCachedBitmap(const Text: string; const Style: TCommentFormat): GpBitmap;
    function LoadLogo: GpBitmap;
    procedure NotifyStatusChanged(CommentID: Integer);
    procedure ReportLog(const Info: string; Level: TLogType = logInfo);
  protected
    procedure Execute; override;
  public
    // Published and consumed together under GraphicSharedMutex.
    MTitleText, MTitleFontName: string;
    MTitleTop, MTitleLeft: Integer;
    MTitleFontSize: Single;
    MTitleFontColor: TAlphaColor;
    MDoUpdate, MDoEsc: Boolean;
    constructor Create(Width, Height: Integer; RenderList: TLiveCommentCollection;
      UpdateQueue: TRenderUnitQueue);
    destructor Destroy; override;
    property FramesCount: Int64 read FCounter;
    property RenderMS: Int64 read FRenderMS;
    property OverheadMS: Int64 read FOverheadMS;
    property ScreenFullCount: Int64 read FScreenFull;
    property MaxBufferCount: Int64 read FMaxBufferCount;
  end;

implementation

uses
  CtrlForm, CfgForm, LogForm;

procedure CheckGdip(Status: GpStatus);
begin
  if Status <> IGDIPlusEmbedded.Ok then
    raise EInvalidOperation.CreateFmt('GDI+ status %d', [Ord(Status)]);
end;

procedure DisposeBitmap(var Bitmap: GpBitmap);
begin
  if Assigned(Bitmap) then begin
    GdipDisposeImage(Bitmap);
    Bitmap := nil;
  end;
end;

destructor TCommentUnit.Destroy;
begin
  DisposeBitmap(Bitmap);
  inherited;
end;

constructor TRenderThread.Create(Width, Height: Integer; RenderList: TLiveCommentCollection;
  UpdateQueue: TRenderUnitQueue);
var
  BorderWidth: Integer;
begin
  inherited Create(True);
  FWidth := Width;
  FHeight := Height;
  FRenderList := RenderList;
  FUpdateQueue := UpdateQueue;
  FRefInterval := 1000 div EnsureRange(frmConfig.IntegerItems['Display.ReferenceFPS'], 1, 1000);
  FMaxMovement := EnsureRange(frmConfig.IntegerItems['Display.MaxMovement'], 1, 1000);
  FHeightZoom := EnsureRange(frmConfig.IntegerItems['Display.HeightZoom'], 0, 150) / 100;
  FOverlayLimit := EnsureRange(frmConfig.IntegerItems['Display.OverlayLimit'], 1, 5);
  FLogoFileName := ExtractFilePath(ParamStr(0)) + 'logo.png';
  if not FileExists(FLogoFileName) then FLogoFileName := '';
  FLogoAlign := frmConfig.IntegerItems['LOGO.Align'];
  FLogoLeft := frmConfig.IntegerItems['LOGO.Left'];
  FLogoTop := frmConfig.IntegerItems['LOGO.Top'];

  CheckGdip(GdipStringFormatGetGenericTypographic(FPStringFormat));
  CheckGdip(GdipCreatePath(FillModeAlternate, FPPath));
  BorderWidth := EnsureRange(frmConfig.IntegerItems['Display.BorderWidth'], 0, 5);
  if BorderWidth > 0 then begin
    CheckGdip(GdipCreatePen1(ParseAlphaColor(frmConfig.StringItems['Display.BorderColor'],
      TAlphaColors.Black), BorderWidth, UnitWorld, FPPen));
    CheckGdip(GdipSetPenLineJoin(FPPen, LineJoinRound));
  end;
end;

destructor TRenderThread.Destroy;
begin
  inherited Destroy;
  DisposeBitmap(FTitleBitmap);
  DisposeBitmap(FLogoBitmap);
  if Assigned(FPPen) then GdipDeletePen(FPPen);
  if Assigned(FPPath) then GdipDeletePath(FPPath);
  if Assigned(FPStringFormat) then GdipDeleteStringFormat(FPStringFormat);
end;

function RenderFontSize(Value: Single): Single;
begin
  // Protocol font sizes below the UI minimum are valid.
  if IsNan(Value) then Exit(1);
  Result := EnsureRange(Value, Single(1), Single(256));
end;

function TRenderThread.BuildTextPath(const Text: string; const Style: TCommentFormat): TRect;
var
  Family: GpFontFamily;
  Layout, Ink: TIGPRectF;
begin
  Layout := Default(TIGPRectF);
  CheckGdip(GdipResetPath(FPPath));
  if GdipCreateFontFamilyFromName(PWideChar(Style.FontName), nil, Family) <> IGDIPlusEmbedded.Ok then
    CheckGdip(GdipGetGenericFontFamilySansSerif(Family));
  try
    CheckGdip(GdipAddPathString(FPPath, PWideChar(Text), Length(Text), Family,
      Style.FontStyle, RenderFontSize(Style.FontSize), @Layout, FPStringFormat));
    CheckGdip(GdipGetPathWorldBounds(FPPath, @Ink, nil, FPPen));
    // Include overhangs, the actual stroke and one antialiasing pixel on all edges.
    Result := TRect.Create(Floor(Ink.X) - 1, Floor(Ink.Y) - 1,
      Ceil(Ink.X + Ink.Width) + 1, Ceil(Ink.Y + Ink.Height) + 1);
  finally
    GdipDeleteFontFamily(Family);
  end;
end;

function NewSurface(Width, Height: Integer; Bits: Pointer; out Graphics: GpGraphics): GpBitmap;
var
  Stride: Integer;
begin
  if (Width <= 0) or (Height <= 0) or (Int64(Width) * Height > 32 * 1024 * 1024) then
    raise ERangeError.CreateFmt('Invalid surface dimensions %d x %d', [Width, Height]);
  // nil scan0 asks GDI+ to own the storage. Otherwise the top-down DIB owns it.
  if Assigned(Bits) then Stride := Width * 4 else Stride := 0;
  CheckGdip(GdipCreateBitmapFromScan0(Width, Height, Stride, PixelFormat32bppPARGB,
    PByte(Bits), Result));
  try
    CheckGdip(GdipGetImageGraphicsContext(Result, Graphics));
    try
      CheckGdip(GdipSetPageUnit(Graphics, UnitPixel));
      CheckGdip(GdipGraphicsClear(Graphics, $00000000));
    except
      GdipDeleteGraphics(Graphics);
      raise;
    end;
  except
    DisposeBitmap(Result);
    raise;
  end;
end;

function TRenderThread.GetCachedBitmap(const Text: string; const Style: TCommentFormat): GpBitmap;
var
  Graphics: GpGraphics;
  Fill: GpSolidFill;
  Bounds: TRect;
begin
  Bounds := BuildTextPath(Text, Style);
  Result := NewSurface(Bounds.Width, Bounds.Height, nil, Graphics);
  try
    try
      CheckGdip(GdipSetSmoothingMode(Graphics, SmoothingModeAntiAlias));
      CheckGdip(GdipTranslateWorldTransform(Graphics, -Bounds.Left, -Bounds.Top, MatrixOrderAppend));
      if Assigned(FPPen) then CheckGdip(GdipDrawPath(Graphics, FPPen, FPPath));
      CheckGdip(GdipCreateSolidFill(Style.FontColor, Fill));
      try
        CheckGdip(GdipFillPath(Graphics, Fill, FPPath));
      finally
        GdipDeleteBrush(Fill);
      end;
    finally
      GdipDeleteGraphics(Graphics);
    end;
  except
    DisposeBitmap(Result);
    raise;
  end;
end;

function TRenderThread.LoadLogo: GpBitmap;
var
  Image: GpBitmap;
  Graphics: GpGraphics;
  Width, Height: UINT;
begin
  CheckGdip(GdipCreateBitmapFromFile(PWideChar(FLogoFileName), Image));
  try
    CheckGdip(GdipGetImageWidth(Image, Width));
    CheckGdip(GdipGetImageHeight(Image, Height));
    FLogoWidth := Width;
    FLogoHeight := Height;
    Result := NewSurface(FLogoWidth, FLogoHeight, nil, Graphics);
    try
      try
        CheckGdip(GdipDrawImageRectI(Graphics, Image, 0, 0, FLogoWidth, FLogoHeight));
      finally
        GdipDeleteGraphics(Graphics);
      end;
    except
      DisposeBitmap(Result);
      raise;
    end;
  finally
    DisposeBitmap(Image);
  end;
end;

procedure TRenderThread.Calculate(Item: TLiveComment);
var
  Bounds: TRect;
  Frames, Distance, Speed: Integer;
begin
  Bounds := BuildTextPath(Item.Content, Item.Body.Format);
  Item.Width := Bounds.Width;
  // HeightZoom changes channel spacing, never the size of the ink bitmap.
  if FHeightZoom <= 0.01 then
    Item.Height := Max(1, Bounds.Height)
  else
    Item.Height := Max(1, Round(FHeightZoom * RenderFontSize(Item.Body.Format.FontSize)));
  if Item.Effect.Display = Scroll then begin
    Item.Left := FWidth - 1;
    Distance := Item.Width + FWidth;
    Frames := Max(1, Item.Effect.StayTime div FRefInterval);
    Speed := Max(1, Distance div Frames);
    if Speed > FMaxMovement then begin
      Speed := FMaxMovement;
      Item.Effect.StayTime := Min(Int64(MaxInt), Int64(Distance) * FRefInterval div FMaxMovement);
    end;
    Item.Effect.Speed := Speed;
  end
  else
    Item.Left := (FWidth - Item.Width) div 2;
  RequestChannel(Item);
end;

function TRenderThread.ConflictTest(Item: TLiveComment; FromPos, ToPos, Layer: Integer): Boolean;
var
  Other: TLiveComment;
  RightEdge: Integer;
  CheckTime, RemainingFrames: Double;
begin
  LiveCommentPoolMutex.Acquire;
  try
    for Other in FRenderList do begin
      if (Other.Status <> LMoving) or (Other.ChannelLayer <> Layer) or
         (Other.ChannelTo < FromPos) or (Other.ChannelFrom > ToPos) then Continue;
      RightEdge := Other.Left + Other.Width;
      if Item.Effect.Display <> Scroll then begin
        if (Other.Effect.Display <> Scroll) or (RightEdge > Item.Left) then Exit(True);
        Continue;
      end;
      if Item.Effect.Speed <= 0 then Exit(True);
      if Other.Effect.Display <> Scroll then begin
        // Compare arrival at the fixed text with its remaining lifetime.
        RemainingFrames := Max(0, Other.Effect.StayTime) / FRefInterval;
        if Item.Left - Item.Effect.Speed * RemainingFrames < RightEdge then Exit(True);
        Continue;
      end;
      if (Other.Effect.Speed <= 0) or (RightEdge > Item.Left) then Exit(True);
      CheckTime := Min((Item.Left + Item.Width) / Item.Effect.Speed,
        RightEdge / Other.Effect.Speed);
      if RightEdge - Other.Effect.Speed * CheckTime >
         Item.Left - Item.Effect.Speed * CheckTime then Exit(True);
    end;
    Result := False;
  finally
    LiveCommentPoolMutex.Release;
  end;
end;

procedure TRenderThread.RequestChannel(Item: TLiveComment);
var
  Layer, Step, First, Last, MaxTop: Integer;
  Entry: TCommentUnit;
begin
  MaxTop := Max(0, FHeight - Item.Height);
  Step := Max(8, Item.Height div 2);
  if Item.Effect.Display = LowerFixed then Step := -Step;
  for Layer := 1 to FOverlayLimit do begin
    if Step < 0 then First := MaxTop else First := 0;
    while (First >= 0) and (First <= MaxTop) do begin
      if Terminated then Exit;
      Last := First + Item.Height - 1;
      if not ConflictTest(Item, First, Last, Layer) then begin
        Entry := TCommentUnit.Create;
        try
          Entry.Left := Item.Left;
          Entry.Top := First;
          Entry.Bitmap := GetCachedBitmap(Item.Content, Item.Body.Format);
          FRenderBuffer.Add(Item.Body.ID, Entry);
        except
          Entry.Free;
          raise;
        end;
        Item.ChannelLayer := Layer;
        Item.ChannelFrom := First;
        Item.ChannelTo := Last;
        Item.Top := First;
        Item.Status := LMoving;
        Exit;
      end;
      Inc(First, Step);
    end;
  end;
  Item.Status := LWait;
  Inc(FScreenFull);
end;

procedure TRenderThread.Update(Item: TLiveComment);
begin
  if Item.Effect.Display = Scroll then begin
    Dec(Item.Left, Item.Effect.Speed);
    if Item.Left <= -Item.Width then begin
      Dec(Item.Effect.RepeatCount);
      if Item.Effect.RepeatCount <= 0 then Item.Status := LDelete
      else Item.Left := FWidth;
    end;
    FRenderBuffer[Item.Body.ID].Left := Item.Left;
  end
  else begin
    if Item.Effect.StayTime <= FRefInterval then Item.Status := LDelete
    else Dec(Item.Effect.StayTime, FRefInterval);
  end;
end;

procedure TRenderThread.NotifyStatusChanged(CommentID: Integer);
begin
  TThread.Queue(Self, procedure
    begin
      if Assigned(frmControl) and frmControl.SysReady then
        frmControl.UpdateListView(CommentID);
    end);
end;

procedure TRenderThread.Remove(Item: TLiveComment);
var
  ID: Integer;
begin
  ID := Item.Body.ID;
  CommentPoolMutex.Acquire;
  try
    Item.Body.Status := Removed;
  finally
    CommentPoolMutex.Release;
  end;
  LiveCommentPoolMutex.Acquire;
  try
    FRenderList.Remove(Item);
  finally
    LiveCommentPoolMutex.Release;
  end;
  FRenderBuffer.Remove(ID);
  NotifyStatusChanged(ID);
end;

procedure TRenderThread.ClearLiveComments;
var
  Item: TLiveComment;
begin
  CommentPoolMutex.Acquire;
  try
    LiveCommentPoolMutex.Acquire;
    try
      for Item in FRenderList do begin
        Item.Body.Status := Removed;
        NotifyStatusChanged(Item.Body.ID);
      end;
      FRenderList.Clear;
    finally
      LiveCommentPoolMutex.Release;
    end;
  finally
    CommentPoolMutex.Release;
  end;
  FRenderBuffer.Clear; // doOwnsValues disposes every cached bitmap
end;

procedure TRenderThread.DoUpdatePool;
var
  Snapshot: TArray<TLiveComment>;
  Item: TLiveComment;
  NewStatus: TCommentStatus;
  Changed: Boolean;
begin
  // Dispatch only appends. This thread alone removes and mutates live items.
  LiveCommentPoolMutex.Acquire;
  try
    Snapshot := FRenderList.ToArray;
  finally
    LiveCommentPoolMutex.Release;
  end;
  if Length(Snapshot) > FMaxBufferCount then FMaxBufferCount := Length(Snapshot);
  for Item in Snapshot do begin
    if Terminated then Exit;
    CommentPoolMutex.Acquire;
    try
      if Item.Body.Status = Removed then Item.Status := LDelete;
    finally
      CommentPoolMutex.Release;
    end;
    try
      case Item.Status of
        LCreated: Calculate(Item);
        LWait: RequestChannel(Item);
        LMoving: Update(Item);
      end;
    except
      on E: Exception do begin
        ReportLog(Format('弹幕 %d 绘制失败 %s', [Item.Body.ID, E.Message]), logWarning);
        Item.Status := LDelete;
      end;
    end;
    if Item.Status = LDelete then begin
      Remove(Item);
      Continue;
    end;
    if Item.Status = LMoving then NewStatus := Displaying else NewStatus := Waiting;
    CommentPoolMutex.Acquire;
    try
      Changed := not (Item.Body.Status in [Removed, NewStatus]);
      if Changed then Item.Body.Status := NewStatus;
    finally
      CommentPoolMutex.Release;
    end;
    if Changed then NotifyStatusChanged(Item.Body.ID);
  end;
end;

procedure TRenderThread.DoDrawHDC(Bits: Pointer);
var
  Frame: GpBitmap;
  Graphics: GpGraphics;
  Entry: TCommentUnit;
  Title: string;
  Style: TCommentFormat;
  TitleLeft, TitleTop, LogoLeft, LogoTop: Integer;
  RefreshTitle: Boolean;
begin
  Style := Default(TCommentFormat);
  GraphicSharedMutex.Acquire;
  try
    Title := MTitleText;
    TitleLeft := MTitleLeft;
    TitleTop := MTitleTop;
    Style.FontName := MTitleFontName;
    Style.FontSize := MTitleFontSize;
    Style.FontColor := MTitleFontColor;
    Style.FontStyle := 1;
    RefreshTitle := MDoUpdate;
    MDoUpdate := False;
  finally
    GraphicSharedMutex.Release;
  end;
  if RefreshTitle then begin
    DisposeBitmap(FTitleBitmap);
    if Title <> '' then
      try
        FTitleBitmap := GetCachedBitmap(Title, Style);
      except
        on E: Exception do ReportLog('标题绘制失败 ' + E.Message, logWarning);
      end;
  end;
  if not Assigned(FLogoBitmap) and (FLogoFileName <> '') then
    try
      FLogoBitmap := LoadLogo;
    except
      on E: Exception do begin
        FLogoFileName := '';
        ReportLog('LOGO 加载失败 ' + E.Message, logWarning);
      end;
    end;

  // PARGB is premultiplied BGRA in little-endian DIB storage. No display-dependent
  // GpCachedBitmap, GDI readback or render-thread DC is involved.
  Frame := NewSurface(FWidth, FHeight, Bits, Graphics);
  try
    if Assigned(FTitleBitmap) then
      CheckGdip(GdipDrawImageI(Graphics, FTitleBitmap, TitleLeft, TitleTop));
    if Assigned(FLogoBitmap) then begin
      LogoLeft := FLogoLeft;
      LogoTop := FLogoTop;
      if FLogoAlign in [1, 2] then begin
        LogoTop := FHeight - FLogoHeight;
        if FLogoAlign = 1 then LogoLeft := 0 else LogoLeft := FWidth - FLogoWidth;
      end;
      CheckGdip(GdipDrawImageI(Graphics, FLogoBitmap, LogoLeft, LogoTop));
    end;
    for Entry in FRenderBuffer.Values do
      CheckGdip(GdipDrawImageI(Graphics, Entry.Bitmap, Entry.Left, Entry.Top));
  finally
    GdipDeleteGraphics(Graphics);
    DisposeBitmap(Frame);
  end;
end;

procedure TRenderThread.Execute;
var
  Frame: TRenderUnit;
  Bits: Pointer;
  Watch: TStopwatch;
  Redraw, Clear: Boolean;
begin
  NameThreadForDebugging('Render');
  FRenderBuffer := TCommentUnits.Create([doOwnsValues]);
  try
    while not Terminated do begin
      RenderSpaceS.Acquire;
      if Terminated then Exit;
      Watch := TStopwatch.StartNew;
      GraphicSharedMutex.Acquire;
      try
        Clear := MDoEsc;
        MDoEsc := False;
        Redraw := MDoUpdate or Clear or (FRenderBuffer.Count > 0);
      finally
        GraphicSharedMutex.Release;
      end;
      if Clear then ClearLiveComments
      else DoUpdatePool;
      Inc(FOverheadMS, Watch.ElapsedMilliseconds);
      if Terminated then Exit;
      if not Redraw and (FRenderBuffer.Count = 0) then begin
        RenderSpaceS.Release;
        RenderWake.WaitFor(INFINITE);
        Continue;
      end;

      Watch := TStopwatch.StartNew;
      Frame := Default(TRenderUnit);
      try
        try
          Frame.Allocate(FWidth, FHeight, Bits);
          DoDrawHDC(Bits);
          if Terminated then Exit;
          UpdateQueueMutex.Acquire;
          try
            FUpdateQueue.Enqueue(Frame);
            Frame.hBitmap := 0; // ownership has passed to the queue
          finally
            UpdateQueueMutex.Release;
          end;
          UpdateS.Release;
          Inc(FCounter);
          Inc(FRenderMS, Watch.ElapsedMilliseconds);
        except
          on E: Exception do begin
            RenderSpaceS.Release;
            ReportLog('提交帧失败 ' + E.Message, logError);
            RenderWake.WaitFor(100);
          end;
        end;
      finally
        Frame.Release;
      end;
    end;
  finally
    FRenderBuffer.Free;
  end;
end;

procedure TRenderThread.ReportLog(const Info: string; Level: TLogType);
begin
  frmLog.LogAdd(Info, '绘制', Level);
end;

end.
