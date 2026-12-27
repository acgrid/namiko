unit HTTPWorker;

interface

uses
  System.Classes, System.SysUtils, System.SyncObjs, System.DateUtils, System.Diagnostics,
  System.Generics.Collections, System.JSON, System.RegularExpressionsCore,
  IdHTTP, IdLogFile, IdComponent, NamikoTypes;

const
  MaxImageBytes = 16 * 1024 * 1024;
  MaxUnixTime = 253402214399; // allow one day for local time conversion

type
  TBoundedStream = class(TMemoryStream)
  private
    FLimit: Integer;
  public
    constructor Create(ALimit: Integer);
    procedure SetSize(const NewSize: Int64); override;
    function Write(const Buffer; Count: TNativeCount): TNativeCount; override;
  end;

  THTTPThread = class(TThread)
  private
    FDeadline: UInt64;
    FStop: TEvent;
  protected
    Worker: TIdHTTP;
    procedure TerminatedSet; override;
    procedure Progress(Sender: TObject; Mode: TWorkMode; Count: Int64); virtual;
    function RequestBytes(const URL: string; Limit: Integer): TBytes;
    function RequestJSON(const URL: string): TJSONValue;
    procedure ReportLog(const Info: string; Level: TLogType = logInfo);
  public
    constructor Create;
    destructor Destroy; override;
  end;

  THTTPAction = (ImageList, ImageDownload, ImageCommit, ImageDiscard, MessageList, MessageDone);
  THTTPJob = record
    Action: THTTPAction;
    ID: Int64;
    ImageKey, BaseURL, Key: string;
    ConnectTimeout, ReadTimeout: Integer;
  end;

  // A single consumer per form. Jobs contain values, never references into UI pools.
  THTTPJobThread = class abstract(THTTPThread)
  private
    FJobs: TThreadedQueue<THTTPJob>;
  protected
    Job: THTTPJob;
    procedure Execute; override;
    procedure TerminatedSet; override;
    procedure ProcessJob; virtual; abstract;
    function ActionURL(const Action: string): string;
    function RequestOK(const Action: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    function Submit(Action: THTTPAction; ID: Int64 = 0; const ImageKey: string = ''): Boolean;
  end;

  THTTPWorkerThread = class(THTTPThread)
  private
    Logger: TIdLogFile;
    FURL, FKey: string;
    FTimeOffset, FInterval, FRetryDelay, FDefaultDuration: Integer;
    FOpacity: Byte;
    FPoolCount: Cardinal;
    FNextID: Int64;
    Hexie: TStringList;
    FHexie: TPerlRegEx;
    FStopwatch: TStopwatch;
    FReqCount, FReqConnTCCount, FReqReadTCCount, FReqClosedCount, FReqErrCount,
      FReqTotalMS, FReqLastMS: Int64;
    procedure InitializeRequest;
    procedure ReadLines(Response: TJSONValue);
    procedure ReadSharedConfiguration;
    function Filtered(const Content: string; const Patterns: TArray<string>): Boolean;
  protected
    procedure Execute; override;
  public
    const DATA_VERSION = '6';
    constructor Create(const AURL, Key, WithLog: string);
    destructor Destroy; override;
    property HexieList: TStringList read Hexie;
    property ReqCount: Int64 read FReqCount;
    property ReqConnTCCount: Int64 read FReqConnTCCount;
    property ReqReadTCCount: Int64 read FReqReadTCCount;
    property ReqClosedCount: Int64 read FReqClosedCount;
    property ReqErrCount: Int64 read FReqErrCount;
    property ReqTotalMS: Int64 read FReqTotalMS;
    property ReqLastMS: Int64 read FReqLastMS;
    property ServerTimeOffset: Integer read FTimeOffset;
  end;

function JSONText(Obj: TJSONObject; const Name: string): string;
function TryJSONInteger(Obj: TJSONObject; const Name: string; MinValue, MaxValue: Int64;
  out Value: Int64): Boolean;
function ReadAuthor(Obj: TJSONObject; out Author: TCommentAuthor; out RecvTime: TTime): Boolean;
function ReadImage(Obj: TJSONObject; out Key, Signature: string; out Size: Int64): Boolean;
function ReadMessage(Obj: TJSONObject; out Kind, Content: string): Boolean;
function ParseUTF8JSON(const Bytes: TBytes): TJSONValue;

implementation

uses
  System.Math, System.NetEncoding, Vcl.GraphUtil, Winapi.Windows, IdExceptionCore,
  CfgForm, CtrlForm, LogForm, HexieForm, ImageMgrForm, MsgViewForm;

constructor TBoundedStream.Create(ALimit: Integer);
begin
  inherited Create;
  if ALimit < 0 then raise EArgumentOutOfRangeException.Create('响应大小限制无效');
  FLimit := ALimit;
end;

procedure TBoundedStream.SetSize(const NewSize: Int64);
begin
  if (NewSize < 0) or (NewSize > FLimit) then
    raise EStreamError.Create('响应超过大小限制');
  inherited SetSize(NewSize);
end;

function TBoundedStream.Write(const Buffer; Count: TNativeCount): TNativeCount;
var
  Offset: Int64;
begin
  // Capacity is rounded up by the RTL and can be reused without SetCapacity.
  Offset := Position;
  if (Count < 0) or (Offset < 0) or (Offset > Int64(FLimit) - Count) then
    raise EStreamError.Create('响应超过大小限制');
  Result := inherited Write(Buffer, Count);
end;

function ParseUTF8JSON(const Bytes: TBytes): TJSONValue;
const
  MaxNesting = 64;
var
  B: Byte;
  Depth: Integer;
  Quoted, Escaped: Boolean;
begin
  if (Length(Bytes) = 0) or not TEncoding.UTF8.IsBufferValid(Pointer(Bytes), Length(Bytes)) then
    raise EConvertError.Create('无效的 UTF-8 数据');
  // The RTL parser descends recursively. Bound nesting before it constructs the tree.
  Depth := 0;
  Quoted := False;
  Escaped := False;
  for B in Bytes do begin
    if Quoted then begin
      if Escaped then Escaped := False
      else if B = Ord('\') then Escaped := True
      else if B = Ord('"') then Quoted := False;
      Continue;
    end;
    case B of
      Ord('"'): Quoted := True;
      Ord('['), Ord('{'): Inc(Depth);
      Ord(']'), Ord('}'): Dec(Depth);
    end;
    if (Depth < 0) or (Depth > MaxNesting) then
      raise EConvertError.Create('JSON 嵌套层数无效');
  end;
  if Quoted or (Depth <> 0) then raise EConvertError.Create('JSON 数据不完整');
  Result := TJSONObject.ParseJSONValue(Bytes, 0, True);
  if not Assigned(Result) then raise EConvertError.Create('无效的 JSON 数据');
end;

function JSONText(Obj: TJSONObject; const Name: string): string;
var
  Field: TJSONValue;
begin
  Field := Obj.GetValue(Name);
  if (Field is TJSONString) or (Field is TJSONNumber) then Result := Field.Value
  else Result := '';
end;

function TryJSONInteger(Obj: TJSONObject; const Name: string; MinValue, MaxValue: Int64;
  out Value: Int64): Boolean;
var
  Text: string;
  C: Char;
begin
  Value := 0;
  Text := JSONText(Obj, Name);
  if (Text = '') or (Length(Text) > 19) then Exit(False);
  for C in Text do
    if not CharInSet(C, ['0'..'9']) then Exit(False);
  Result := TryStrToInt64(Text, Value) and (Value >= MinValue) and (Value <= MaxValue);
end;

function ReadAuthor(Obj: TJSONObject; out Author: TCommentAuthor; out RecvTime: TTime): Boolean;
var
  Timestamp: Int64;
begin
  Author := Default(TCommentAuthor);
  Author.Source := Internet;
  Author.Address := JSONText(Obj, 'IP');
  Author.Reference := JSONText(Obj, 'SID');
  Author.Group := JSONText(Obj, 'UG');
  Result := (Author.Address <> '') and TryJSONInteger(Obj, 'TS', 0, MaxUnixTime, Timestamp);
  if Result then RecvTime := UnixToDateTime(Timestamp, False);
end;

function ReadImage(Obj: TJSONObject; out Key, Signature: string; out Size: Int64): Boolean;
var
  Image: TJSONValue;
begin
  Image := Obj.GetValue('IMG');
  if not (Image is TJSONObject) then Exit(False);
  Key := JSONText(TJSONObject(Image), 'KEY');
  Signature := JSONText(TJSONObject(Image), 'SIGN');
  if not IsValidImageKey(Key) then begin
    frmLog.LogAdd('拒绝非法图片键名', 'HTTP', logWarning);
    Exit(False);
  end;
  Result := TryJSONInteger(TJSONObject(Image), 'SIZE', 1, MaxImageBytes, Size);
end;

function ReadMessage(Obj: TJSONObject; out Kind, Content: string): Boolean;
var
  Message: TJSONValue;
begin
  Message := Obj.GetValue('SRV');
  if not (Message is TJSONObject) then Exit(False);
  Kind := JSONText(TJSONObject(Message), 'TYPE');
  Content := JSONText(TJSONObject(Message), 'MSG');
  Result := (Kind <> '') and (Content <> '');
end;

constructor THTTPThread.Create;
begin
  inherited Create(True);
  FStop := TEvent.Create(nil, True, False, '');
  Worker := TIdHTTP.Create(nil);
  Worker.HTTPOptions := Worker.HTTPOptions + [hoNoProtocolErrorException, hoWantProtocolErrorContent];
  Worker.OnWork := Progress;
end;

destructor THTTPThread.Destroy;
begin
  inherited Destroy;
  Worker.Free;
  FStop.Free;
end;

procedure THTTPThread.TerminatedSet;
begin
  inherited;
  if Assigned(FStop) then FStop.SetEvent;
end;

procedure THTTPThread.Progress(Sender: TObject; Mode: TWorkMode; Count: Int64);
begin
  if Terminated or (GetTickCount64 >= FDeadline) then
    raise EAbort.Create('请求已取消或超时');
end;

procedure THTTPThread.ReportLog(const Info: string; Level: TLogType);
begin
  frmLog.LogAdd(Info, ClassName, Level);
end;

function THTTPThread.RequestBytes(const URL: string; Limit: Integer): TBytes;
var
  Stream: TBoundedStream;
begin
  if Terminated then Abort;
  Stream := TBoundedStream.Create(Limit);
  try
    FDeadline := GetTickCount64 + 30000;
    Worker.Get(URL, Stream);
    if Terminated then Abort;
    if (Worker.ResponseCode <> 200) or (Stream.Size <= 0) or (Stream.Size > Limit) or
       ((Worker.Response.ContentLength > 0) and (Worker.Response.ContentLength <> Stream.Size)) then
      raise EStreamError.CreateFmt('HTTP 返回值 %d，响应长度 %d', [Worker.ResponseCode, Stream.Size]);
    SetLength(Result, Stream.Size);
    Move(Stream.Memory^, Result[0], Stream.Size);
  finally
    Stream.Free;
  end;
end;

function THTTPThread.RequestJSON(const URL: string): TJSONValue;
begin
  Result := ParseUTF8JSON(RequestBytes(URL, 4 * 1024 * 1024));
end;

constructor THTTPJobThread.Create;
begin
  inherited Create;
  FJobs := TThreadedQueue<THTTPJob>.Create(4096, 0, 500);
end;

destructor THTTPJobThread.Destroy;
begin
  inherited Destroy;
  FJobs.Free;
end;

procedure THTTPJobThread.TerminatedSet;
begin
  inherited;
  if Assigned(FJobs) then FJobs.DoShutDown;
end;

function THTTPJobThread.Submit(Action: THTTPAction; ID: Int64; const ImageKey: string): Boolean;
var
  Pending: THTTPJob;
begin
  if Terminated or frmControl.Closing then Exit(False);
  Pending.Action := Action;
  Pending.ID := ID;
  Pending.ImageKey := ImageKey;
  Pending.BaseURL := frmControl.editNetHost.Text;
  Pending.Key := TNetEncoding.URL.Encode(frmControl.NetPassword);
  Pending.ConnectTimeout := EnsureRange(frmConfig.IntegerItems['HTTP.ConnTimeout'], 500, 10000);
  Pending.ReadTimeout := EnsureRange(frmConfig.IntegerItems['HTTP.RecvTimeout'], 500, 10000);
  Result := FJobs.PushItem(Pending) = wrSignaled;
  if not Result then ReportLog('任务队列已满，请稍后重试', logWarning);
end;

function THTTPJobThread.ActionURL(const Action: string): string;
begin
  Result := Format('%s?action=%s&key=%s', [Job.BaseURL, Action, Job.Key]);
end;

function THTTPJobThread.RequestOK(const Action: string): Boolean;
var
  Root: TJSONValue;
begin
  Root := RequestJSON(ActionURL(Action) + '&id=' + IntToStr(Job.ID));
  try
    Result := (Root is TJSONObject) and (JSONText(TJSONObject(Root), 'Result') = 'OK');
    if not Result then ReportLog(Action + ' 请求被拒绝', logWarning);
  finally
    Root.Free;
  end;
end;

procedure THTTPJobThread.Execute;
begin
  NameThreadForDebugging(ClassName);
  while not Terminated do begin
    if FJobs.PopItem(Job) <> wrSignaled then Continue;
    if Terminated then Exit;
    try
      Worker.ConnectTimeout := Job.ConnectTimeout;
      Worker.ReadTimeout := Job.ReadTimeout;
      ProcessJob;
    except
      on E: Exception do
        if not Terminated then ReportLog(E.Message, logWarning);
    end;
  end;
end;

constructor THTTPWorkerThread.Create(const AURL, Key, WithLog: string);
begin
  inherited Create;
  FURL := AURL;
  FKey := TNetEncoding.URL.Encode(Key);
  if WithLog <> '' then begin
    Logger := TIdLogFile.Create(nil);
    Logger.Filename := WithLog;
    Logger.ReplaceCRLF := True;
    Logger.LogTime := True;
    Logger.Active := True;
    Worker.Intercept := Logger;
  end;
  Hexie := TStringList.Create;
  Hexie.Assign(frmWordList.HexieList.Lines);
  FHexie := TPerlRegEx.Create;
  ReadSharedConfiguration;
end;

destructor THTTPWorkerThread.Destroy;
begin
  inherited Destroy;
  Logger.Free;
  Hexie.Free;
  FHexie.Free;
end;

// Called on the main thread. Workers do not traverse the UI's configuration dictionary.
procedure THTTPWorkerThread.ReadSharedConfiguration;
begin
  with frmConfig do begin
    FInterval := EnsureRange(IntegerItems['HTTP.Interval'], 50, 10000);
    FOpacity := EnsureRange(IntegerItems['NetComment.Opacity'], 0, 255);
    Worker.ConnectTimeout := EnsureRange(IntegerItems['HTTP.ConnTimeout'], 500, 10000);
    Worker.ReadTimeout := EnsureRange(IntegerItems['HTTP.RecvTimeout'], 500, 10000);
    FRetryDelay := EnsureRange(IntegerItems['HTTP.RetryDelay'], 100, 60000);
  end;
  FDefaultDuration := Max(1, frmControl.NetDefaultDuration);
  CommentPoolMutex.Acquire;
  try
    FPoolCount := frmControl.CommentPool.Count;
  finally
    CommentPoolMutex.Release;
  end;
end;

procedure THTTPWorkerThread.InitializeRequest;
var
  Root: TJSONValue;
  Obj: TJSONObject;
  Version: string;
  Timestamp: Int64;
begin
  Root := RequestJSON(Format('%s?action=init&key=%s', [FURL, FKey]));
  try
    if not (Root is TJSONObject) then raise EConvertError.Create('init 响应应为对象');
    Obj := TJSONObject(Root);
    Version := JSONText(Obj, 'Version');
    if Version <> DATA_VERSION then
      raise EConvertError.CreateFmt('服务器版本缺失或不兼容 "%s"，本地版本 %s', [Version, DATA_VERSION]);
    if not TryJSONInteger(Obj, 'Timestamp', 0, MaxUnixTime, Timestamp) or
       not TryJSONInteger(Obj, 'FrontID', 0, High(Int64), FNextID) then
      raise EConvertError.Create('init 时间戳或起始 ID 无效');
    FTimeOffset := EnsureRange((DateTimeToUnix(Now, False) - Timestamp) * 1000,
      Int64(Low(Integer)), Int64(High(Integer)));
    ReportLog('开始接收网络弹幕，起始 ID ' + IntToStr(FNextID));
  finally
    Root.Free;
  end;
end;

procedure THTTPWorkerThread.Execute;
var
  Response: TJSONValue;
  Delay: Integer;
begin
  NameThreadForDebugging('HTTP');
  try
    InitializeRequest;
  except
    on E: Exception do begin
      if not Terminated then ReportLog('连接失败 ' + E.Message, logError);
      Exit;
    end;
  end;
  Delay := FInterval;
  while not Terminated do begin
    if FStop.WaitFor(Delay) <> wrTimeout then Exit;
    Synchronize(ReadSharedConfiguration);
    if Terminated then Exit;
    Inc(FReqCount);
    Delay := FInterval;
    try
      FStopwatch := TStopwatch.StartNew;
      try
        Response := RequestJSON(Format('%s?action=fetch&key=%s&fromID=%d&totalc=%d',
          [FURL, FKey, FNextID, FPoolCount]));
      finally
        FReqLastMS := FStopwatch.ElapsedMilliseconds;
        Inc(FReqTotalMS, FReqLastMS);
      end;
      try
        ReadLines(Response);
      finally
        Response.Free;
      end;
    except
      on E: Exception do begin
        if Terminated then Exit;
        if E is EIdConnectTimeout then Inc(FReqConnTCCount)
        else if E is EIdReadTimeout then Inc(FReqReadTCCount)
        else if E is EIdClosedSocket then Inc(FReqClosedCount)
        else Inc(FReqErrCount);
        ReportLog('轮询失败 ' + E.Message, logWarning);
        Delay := FRetryDelay;
      end;
    end;
  end;
end;

function THTTPWorkerThread.Filtered(const Content: string; const Patterns: TArray<string>): Boolean;
var
  Pattern: string;
begin
  FHexie.Subject := Content;
  for Pattern in Patterns do begin
    if Trim(Pattern) = '' then Continue;
    try
      FHexie.RegEx := Pattern;
      if FHexie.Match then Exit(True);
    except
      on E: Exception do ReportLog('正则表达式错误 ' + E.Message, logWarning);
    end;
  end;
  Result := False;
end;

procedure THTTPWorkerThread.ReadLines(Response: TJSONValue);
var
  Value: TJSONValue;
  Obj: TJSONObject;
  ThisID, ImageSize, Number: Int64;
  Received, LocalTime: TTime;
  Author: TCommentAuthor;
  ThisFormat: TCommentFormat;
  ThisEffect: TCommentEffect;
  Key, Signature, MsgType, Content, Field: string;
  FontSize: Double;
  Images, Messages: Integer;
  Patterns: TArray<string>;
begin
  if not (Response is TJSONArray) then raise EConvertError.Create('fetch 响应应为数组');
  HexieMutex.Acquire;
  try
    Patterns := Hexie.ToStringArray;
  finally
    HexieMutex.Release;
  end;
  LocalTime := Now;
  Images := 0;
  Messages := 0;
  for Value in TJSONArray(Response) do begin
    if Terminated then Exit;
    if not (Value is TJSONObject) then Continue;
    Obj := TJSONObject(Value);
    // Advance even past a filtered or malformed row so it cannot stall the batch.
    if not TryJSONInteger(Obj, 'ID', 1, High(Int64), ThisID) then Continue;
    if ThisID > FNextID then FNextID := ThisID;
    try
      if not ReadAuthor(Obj, Author, Received) then Continue;
      Content := JSONText(Obj, 'DM');
      if Content <> '' then begin
        if (Length(Content) > 4096) or Filtered(Content, Patterns) then Continue;
        ThisFormat := Default(TCommentFormat);
        ThisFormat.DefaultName := True;
        ThisFormat.DefaultSize := True;
        ThisFormat.DefaultColor := True;
        ThisFormat.DefaultStyle := True;
        ThisEffect := Default(TCommentEffect);
        ThisEffect.Display := Scroll;
        ThisEffect.StayTime := FDefaultDuration;
        ThisEffect.RepeatCount := 1;

        Field := JSONText(Obj, 'FN');
        if (Field <> '') and (Field <> 'DEF_FN') and (Length(Field) <= 128) then begin
          ThisFormat.FontName := Field;
          ThisFormat.DefaultName := False;
        end;
        if TryStrToFloat(JSONText(Obj, 'FS'), FontSize, TFormatSettings.Invariant) and
           (FontSize >= 1) and (FontSize <= 256) then begin
          ThisFormat.FontSize := FontSize;
          ThisFormat.DefaultSize := False;
        end;
        Field := JSONText(Obj, 'FC');
        if (Field <> '') and (Field <> 'DEF_FC') and (Length(Field) <= 32) then begin
          ThisFormat.FontColor := ColorToAlphaColor(WebColorStrToColor(Field), FOpacity);
          ThisFormat.DefaultColor := False;
        end;
        if TryJSONInteger(Obj, 'DISPLAY', 0, Ord(High(TCommentEffectType)), Number) then
          ThisEffect.Display := TCommentEffectType(Number);
        if TryJSONInteger(Obj, 'STAY', 1, 600000, Number) then ThisEffect.StayTime := Number;
        Synchronize(procedure
          begin
            if not Terminated and not frmControl.Closing then
              frmControl.AppendNetComment(ThisID, LocalTime, Received, Author, Content, ThisFormat, ThisEffect);
          end);
      end
      else if ReadImage(Obj, Key, Signature, ImageSize) then begin
        Inc(Images);
        Synchronize(procedure
          begin
            if not Terminated and not frmControl.Closing then
              frmImageManager.AddImageComment(ThisID, Received, 0, Author, Key, Signature, ImageSize);
          end);
      end
      else if ReadMessage(Obj, MsgType, Content) then begin
        Inc(Messages);
        Synchronize(procedure
          begin
            if not Terminated and not frmControl.Closing then
              frmMessages.AddSrvMessage(ThisID, Received, Author, MsgType, Content);
          end);
      end;
    except
      on E: Exception do ReportLog(Format('跳过 ID %d，%s', [ThisID, E.Message]), logWarning);
    end;
  end;
  if (Images > 0) or (Messages > 0) then
    Synchronize(procedure
      begin
        if Terminated or frmControl.Closing then Exit;
        frmControl.TrayIcon.BalloonTitle := '新的图片或会场消息';
        frmControl.TrayIcon.BalloonHint := Format('刚才接收到%u条图片，%u个会场消息。', [Images, Messages]);
        frmControl.TrayIcon.ShowBalloonHint;
      end);
end;

end.
