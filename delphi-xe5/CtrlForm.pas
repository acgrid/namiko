unit CtrlForm;

interface

uses
  Winapi.Windows, Winapi.Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  StdCtrls, ExtCtrls, ComCtrls,
  Menus, Math, SyncObjs, System.Generics.Collections,
  IdContext, IdIntercept, IdServerInterceptLogBase, IdServerInterceptLogFile,
  Dialogs, System.UITypes,
  IdSocketHandle, IdGlobal,
  StrUtils, DateUtils,
  ShellAPI, ActiveX, IdExceptionCore, IdUDPBase, IdUDPServer,
  System.UIConsts, System.Types, IdComponent, IdBaseComponent,
  Vcl.Grids, Vcl.ValEdit, NamikoTypes,
  UDPHandleThread, RenderThread, UpdateThread, DispatchThread, HTTPWorker, TCPClientWorker,
  LogForm, CfgForm;

const
  KEY = 'saf32459090sua0fj23jnroiahfaj23-ir512nmrpaf314';

  L_Console = '控制台';
  L_XMLFile = '文件';
  DET = #9+#9;
  CRLF = #13+#10;

  T_ID = 0;
  T_LTIME = 1;
  //T_RTIME = 1;
  T_TEXT = 2;
  T_SRC = 3;
  T_FORMAT = 4;
  T_DISP = 5;
  T_CYCLE = 6;
  T_OCTIME = 7;
  //T_STATUS = 8;

  SW_BANNED = 128;
  SW_CONSOLE = 64;
  SW_EFFECT = 56;
  SW_E_UFIXED = 16;
  SW_E_DFIXED = 24;
  SW_E_FLYING = 32;
  SW_STATUS = 7;
  SW_S_INIT = 1;
  SW_S_PROC = 2;
  SW_S_WAIT = 3;
  SW_S_DISP = 4;
  SW_S_DONE = 7;

  //DEFAULT_BORDER_WIDTH = 2;
  //DEFAULT_BORDER_COLOR = $FF000000; // Pure Black

type
  TfrmControl = class(TForm)
    btnCCWork: TButton;
    TimerGeneral: TTimer;
    grpGuestCommentSet: TGroupBox;
    grpOfficialComment: TGroupBox;
    cobNetCFontName: TComboBox;
    cobOfficialCFontName: TComboBox;
    btnOfficialSend: TButton;
    grpSpecialEffects: TRadioGroup;
    editOfficialCommentPara: TLabeledEdit;
    grpTiming: TRadioGroup;
    Statusbar: TStatusBar;
    ListComments: TListView;
    grpComm: TGroupBox;
    editNetPassword: TLabeledEdit;
    editNetPort: TLabeledEdit;
    editNetHost: TLabeledEdit;
    btnOpenFilter: TButton;
    btnSaveComment: TButton;
    btnLoadComment: TButton;
    btnExit: TButton;
    cobNetCFontSize: TComboBox;
    cobNetCFontColor: TShape;
    ColorDialog: TColorDialog;
    cobNetCFontBold: TCheckBox;
    cobOfficialCFontSize: TComboBox;
    cobOfficialCFontBold: TCheckBox;
    cobOfficialCFontColor: TShape;
    btnNetStart: TButton;
    SaveDialog: TSaveDialog;
    btnEscAll: TButton;
    btnHideCtrl: TButton;
    EditDispatchKey: THotKey;
    lblCallConsole: TLabel;
    btnSetFixedLabel: TButton;
    editOfficialCommentParaUpDown: TUpDown;
    editStdShowTime: TLabeledEdit;
    editOfficialCommentDuration: TLabeledEdit;
    ChkAutoStartNet: TCheckBox;
    btnClearList: TButton;
    BtnFreezing: TButton;
    DelayProgBar: TProgressBar;
    EdtNetDelay: TLabeledEdit;
    IdUDPServerCCRecv: TIdUDPServer;
    ButtonTerminateThread: TButton;
    ButtonStartThreads: TButton;
    BtnLogShow: TButton;
    BtnConfig: TButton;
    RadioGroupModes: TRadioGroup;
    BtnReloadCfg: TButton;
    StatValueList: TValueListEditor;
    editOfficialComment: TMemo;
    btnSetLabelText: TButton;
    BtnImageWindow: TButton;
    BtnMessageWindow: TButton;
    TrayIcon: TTrayIcon;
    editNetTCP: TLabeledEdit;
    procedure btnCCShowClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure btnCCWorkClick(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure TimerGeneralTimer(Sender: TObject);
    procedure btnSetFixedLabelClick(Sender: TObject);
    procedure btnOpenFilterClick(Sender: TObject);
    procedure btnExitClick(Sender: TObject);
    procedure cobNetCFontColorMouseDown(Sender: TObject;
      Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure cobOfficialCFontColorMouseDown(Sender: TObject;
      Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure btnOfficialSendClick(Sender: TObject);
    procedure btnLoadCommentClick(Sender: TObject);
    procedure btnSaveCommentClick(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure btnHideCtrlClick(Sender: TObject);
    procedure EditDispatchKeyChange(Sender: TObject);
    procedure editNetPortChange(Sender: TObject);
    procedure cobNetCFontSizeKeyPress(Sender: TObject; var Key: Char);
    procedure cobOfficialCFontSizeKeyPress(Sender: TObject; var Key: Char);
    procedure editTimingInvChange(Sender: TObject);
    procedure editStdShowTimeChange(Sender: TObject);
    procedure btnNetStartClick(Sender: TObject);
    procedure cobNetCFontNameChange(Sender: TObject);
    procedure cobNetCFontSizeChange(Sender: TObject);
    procedure cobNetCFontBoldClick(Sender: TObject);
    procedure cobOfficialCFontNameChange(Sender: TObject);
    procedure cobOfficialCFontSizeChange(Sender: TObject);
    procedure cobOfficialCFontBoldClick(Sender: TObject);
    procedure grpSpecialEffectsClick(Sender: TObject);
    procedure grpTimingClick(Sender: TObject);
    procedure btnClearListClick(Sender: TObject);
    procedure BtnFreezingClick(Sender: TObject);
    procedure ListCommentsDblClick(Sender: TObject);
    procedure ListCommentsKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure editNetPasswordChange(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure EdtNetDelayChange(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure ButtonTerminateThreadClick(Sender: TObject);
    procedure ButtonStartThreadsClick(Sender: TObject);
    procedure BtnLogShowClick(Sender: TObject);
    procedure BtnConfigClick(Sender: TObject);
    procedure RadioGroupModesClick(Sender: TObject);
    procedure BtnReloadCfgClick(Sender: TObject);
    procedure editOfficialCommentDurationChange(Sender: TObject);
    procedure btnEscAllClick(Sender: TObject);
    procedure btnSetLabelTextClick(Sender: TObject);
    procedure editOfficialCommentKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure editOfficialCommentKeyPress(Sender: TObject; var Key: Char);
    procedure BtnImageWindowClick(Sender: TObject);
    procedure BtnMessageWindowClick(Sender: TObject);
    procedure TrayIconClick(Sender: TObject);

  private
    { Private declarations }
    FStopping, FClosing: Boolean;
    FImageWorker, FMessageWorker: THTTPJobThread;
    CCWindowShow, CCWindowWorking, Fetching, AddOCWorking : Boolean;
    DispatchKey : WPARAM;
    XMLDelay : Integer;

    procedure WMHotKey(var Msg : TWMHotKey); message WM_HOTKEY;

    procedure CreateCommentWindow();
    procedure StartThreads();
    procedure TerminateThreads;
    function FinishThreads(Wait: Boolean = True): Boolean;
    procedure DrainFrames;
    function FindCommentLocked(CommentID: Integer): TComment;
    procedure SafeFontName(var FontName: string; Fallback: string);
  public
    { Public declarations }
    TimeZoneBias: Integer;
    RemoteTime, InternalTime, RemoteTimeOffset, InternalTimeOffset : TTime;
    Networking, SysReady, AutoStart, Freezing: Boolean;
    CommMode, CommUDPPort: Cardinal;
    CurrListIndex: Cardinal;
    ClearedItemCount: Cardinal;
    // Environment Variables
    ScreenWidth, ScreenHeight: Integer;
    // Internet Runtime Variables
    NetPassword, NetDefaultFontName: string;
    NetDefaultFontSize: Real;
    NetDefaultFontColor: TAlphaColor;
    NetDefaultFontStyle: Cardinal;
    NetDefaultDuration: Integer;
    NetDefaultOpacity: Byte;
    NetDelayDuration: Integer;
    // Official Runtime Variables
    OfficialFontName: string;
    OfficialFontSize: Real;
    OfficialFontColor: TAlphaColor;
    OfficialFontStyle: Cardinal;
    OfficialDuration: Integer;
    OfficialRepeat: Integer;
    OfficialOpacity: Byte;
    // Title Variables
    MTitleText: string;
    MTitleTop, MTitleLeft: Integer;
    MTitleFontName: string;
    MTitleFontSize: Real;
    MTitleFontColor: TAlphaColor;
    // CONTAINERS <<SHOULD BE FREED MANUALLY>>
    CommentPool: TCommentCollection;
    LiveCommentPool: TLiveCommentCollection;
    UpdateQueue: TRenderUnitQueue;
    // TListView Wrapper
    ListViewOffset: Integer;
    // Threads
    RThread: TRenderThread;
    UThread: TUpdateThread;
    DThread: TDispatchThread;
    HThread: THTTPWorkerThread;
    TCPThread: TCPClientThread;
    function SubmitJob(Action: THTTPAction; ID: Int64 = 0; const ImageKey: string = ''): Boolean;
    // New Procedures
    procedure UpdateListView(const CommentID: Integer); // called by AppendListView
    procedure AppendListView(const AComment: TComment);
    procedure AppendComment(var AComment: TComment; ToListView: Boolean = True); // MUTEX, called by AppendXComment()
    procedure AppendNetComment(LID: Int64; LTime: TTime; RTime: TTime; Author: TCommentAuthor; AContent: string; AFormat: TCommentFormat; AEffect: TCommentEffect);
    procedure AppendConsoleComment(AContent: string; AEffect: TCommentEffect; AFormat: TCommentFormat);
    procedure AppendLocalComment(LTime: TTime; RTime: TTime; AContent: string; AEffect: TCommentEffect; AFormat: TCommentFormat);
    procedure UpdateCaption();
    procedure SaveSetting();
    procedure LoadSetting();
    procedure ReloadControls();
    // Old Procedures
    property Closing: Boolean read FClosing;
    procedure LogEvent(Info: string; Level: TLogType = logInfo);
  end;

var
  frmControl: TfrmControl;
  // Thread Sync Objects
  SharedConfigurationMutex, GraphicSharedMutex, HexieMutex,
  CommentPoolMutex, LiveCommentPoolMutex, UpdateQueueMutex: TCriticalSection;
  UpdateLockEvent: TLightweightEvent;
  DispatchEvent, RenderWake: TEvent;
  UpdateS, RenderSpaceS: TSemaphore;
  // Comment Layered Window
  CCWnd,hInst: THandle;
  CCWinClass: TWndClassEx; // WNDCLASSEX wndcls;
  CCWinPos: TRect;

function WaitForWorker(Worker: TThread): Boolean;
function EncrypKey(Src: string; Key: string): string;
function UncrypKey(Src: string; Key: string): string;

function ColorToAlphaColor(Color: TColor; Opacity: Byte): TAlphaColor;
function ParseAlphaColor(const Text: string; Fallback: TAlphaColor): TAlphaColor;

function ShiftStateToInt(Shift: TShiftState): Cardinal;

implementation

{$R *.dfm}
uses
  SetupForm, HexieForm, DemoForm, ImageMgrForm, MsgViewForm, ImageViewForm, HTTPMsgWorker, HTTPImageWorker;

procedure TfrmControl.AppendListView(const AComment: TComment);
begin
  with ListComments.Items.Add do begin
    Caption := '待';
    SubItems.Add(IntToStr(AComment.ID));
    SubItems.Add(TimeToStr(AComment.Time));
    SubItems.Add(StringReplace(AComment.Content, #13, '\n', [rfReplaceAll]));
    case AComment.Author.Source of
      Internet: SubItems.Add(AComment.Author.Reference + '|' + AComment.Author.Address);
      Console: SubItems.Add(L_Console);
      XML: SubItems.Add(L_XMLFile);
    end;
    SubItems.Add(Format('%s|%.1f|%s|%s',[AComment.Format.FontName,AComment.Format.FontSize,IntToHex(AComment.Format.FontColor,8),IfThen(AComment.Format.FontStyle = 1,'B','R')]));
    case AComment.Effect.Display of
      Scroll: SubItems.Add('飞行');
      UpperFixed: SubItems.Add('顶部');
      LowerFixed: SubItems.Add('底部');
    end;
    SubItems.Add(IntToStr(AComment.Effect.RepeatCount));
    SubItems.Add(IntToStr(AComment.Effect.StayTime));
  end;
end;

// IDs are normally contiguous, but the view can be cleared independently.
function TfrmControl.FindCommentLocked(CommentID: Integer): TComment;
var
  Item: TComment;
begin
  if (CommentID > 0) and (CommentID <= CommentPool.Count) and
     (CommentPool[CommentID - 1].ID = CommentID) then
    Exit(CommentPool[CommentID - 1]);
  for Item in CommentPool do
    if Item.ID = CommentID then Exit(Item);
  Result := nil;
end;

procedure TfrmControl.UpdateListView(const CommentID: Integer);
const
  StatusText: array[TCommentStatus] of string = ('待', '进', '起', '等', '飞', '出', '退');
var
  Item: TComment;
  Status: TCommentStatus;
  Index: Integer;
  Row: TListItem;
  IDText: string;
begin
  Index := CommentID - ListViewOffset - 1;
  if Index < 0 then Exit;
  IDText := IntToStr(CommentID);
  if (Index >= ListComments.Items.Count) or (ListComments.Items[Index].SubItems[T_ID] <> IDText) then begin
    // A comment added with ToListView=False may have left a gap in the visible IDs.
    Index := -1;
    for Row in ListComments.Items do
      if Row.SubItems[T_ID] = IDText then begin
        Index := Row.Index;
        Break;
      end;
    if Index < 0 then Exit;
  end;
  CommentPoolMutex.Acquire;
  try
    Item := FindCommentLocked(CommentID);
    if not Assigned(Item) then Exit;
    Status := Item.Status;
  finally
    CommentPoolMutex.Release;
  end;
  ListComments.Items[Index].Caption := StatusText[Status];
end;

procedure TfrmControl.AppendComment(var AComment: TComment; ToListView: Boolean = True);
begin
  if ToListView then AppendListView(AComment);
  // Do not change these two lines
  AComment.Content := StringReplace(AComment.Content,'\n', #13, [rfReplaceAll]);
  CommentPoolMutex.Acquire;
  try
    CommentPool.Add(AComment);
  finally
    CommentPoolMutex.Release;
  end;
  DispatchEvent.SetEvent;
end;

procedure TfrmControl.AppendNetComment(LID: Int64; LTime: TTime; RTime: TTime; Author: TCommentAuthor; AContent: string; AFormat: TCommentFormat; AEffect: TCommentEffect);
var
  ThisComment: TComment;
begin
  ThisComment := TComment.Create;
  ThisComment.RID := LID;
  ThisComment.Time := LTime + (NetDelayDuration + Random(3000)) / 86400000; // TODO
  ThisComment.Content := AContent;
  ThisComment.Author := Author;
  ThisComment.Format := AFormat;
  with ThisComment.Format do begin
    if DefaultName then FontName := NetDefaultFontName;
    if DefaultSize then FontSize := NetDefaultFontSize;
    if DefaultColor then FontColor := NetDefaultFontColor;
    if DefaultStyle then FontStyle := NetDefaultFontStyle;
  end;
  ThisComment.Effect := AEffect;
  ThisComment.Status := Created;
  AppendComment(ThisComment);
end;

procedure TfrmControl.AppendConsoleComment(AContent: string; AEffect: TCommentEffect; AFormat: TCommentFormat);
var
  ThisComment: TComment;
begin
  ThisComment := TComment.Create;
  ThisComment.Time := Now(); // TODO
  ThisComment.Content := AContent;
  ThisComment.Author.Source := Console;
  ThisComment.Format := AFormat;
  ThisComment.Effect := AEffect;
  ThisComment.Status := Created;
  AppendComment(ThisComment);
end;

procedure TfrmControl.AppendLocalComment(LTime: TTime; RTime: TTime; AContent: string; AEffect: TCommentEffect; AFormat: TCommentFormat);
var
  ThisComment: TComment;
begin
  ThisComment := TComment.Create;
  ThisComment.Time := LTime;
  ThisComment.Author.Source := XML;
  ThisComment.Content := AContent;
  ThisComment.Effect := AEffect;
  ThisComment.Format := AFormat;
  ThisComment.Status := Created;
  AppendComment(ThisComment);
end;

procedure TfrmControl.btnCCShowClick(Sender: TObject);
begin
  FormDimSet.Show;
end;

procedure TfrmControl.CreateCommentWindow;
var
  Initial: TRenderUnit;
  Bits: Pointer;
begin
  if CCWnd > 0 then Exit; // Already Created
  hInst := GetModuleHandle(nil); // HINSTANCE hInstance=AfxGetInstanceHandle();
  CCWinClass.cbSize := SizeOf(TWndClassEx); // wndcls.cbSize=sizeof(WNDCLASSEX);
  CCWinClass.lpszClassName := 'MyLayeredWindow'; // wndcls.lpszClassName=lpszClassName;
  CCWinClass.style := CS_DBLCLKS or CS_HREDRAW or CS_VREDRAW; //wndcls.style=CS_DBLCLKS|CS_HREDRAW|CS_VREDRAW;
  CCWinClass.hInstance := hInst; //wndcls.hInstance=hInstance;
  CCWinClass.lpfnWndProc := @DefWindowProc; //wndcls.lpfnWndProc=::DefWindowProc;
  CCWinClass.cbClsExtra := 0; //以下两个域用于在类结构和Windows内部保存的窗口结构
  CCWinClass.cbWndExtra := 0; //中预留一些额外空间.
  CCWinClass.hIcon := 0; // wndcls.hIcon=NULL;
  CCWinClass.hIconsm := 0;
  CCWinClass.hCursor := LoadCursor(0,IDC_Arrow); // wndcls.hCursor=::LoadCursor(NULL,IDC_ARROW);
  //GetStockObject 获取一个图形对象,在这里是获取绘制窗口背景的刷子,返回一个白色刷  子的句柄.
  CCWinClass.hbrBackground := HBRUSH(COLOR_BTNFACE+1); // wndcls.hbrBackground=(HBRUSH)(COLOR_BTNFACE+1);
  CCWinClass.lpszMenuName := nil; //wndcls.lpszMenuName=NULL;

  //向Windows 注册窗口类.
  if RegisterClassEx(CCWinClass) = 0 then begin
    LogEvent('弹幕窗体类注册失败', logError);
    Exit;
  end;

  CCWnd := CreateWindowEx(
    WS_EX_TOOLWINDOW or WS_EX_TOPMOST or WS_EX_LAYERED or WS_EX_TRANSPARENT, //扩展的窗口风格.
    CCWinClass.lpszClassName, //类名.
    'Hello Window', //窗口标题.
    WS_POPUP or WS_VISIBLE, //窗口风格.
    CCWinPos.Left, //窗口左上角相对于屏幕左上角的初始位置x.
    CCWinPos.Top, //....右y.
    CCWinPos.Width, //窗口宽度x.
    CCWinPos.Height, //窗口高度y.
    0, //父窗口句柄.
    0, //窗口菜单句柄.
    hInst, //程序实例句柄.
    nil); //创建参数指针.
  if CCWnd = 0 then
    LogEvent('弹幕窗体创建失败', logError)
  else
  begin
    Initial := Default(TRenderUnit);
    try
      try
        Initial.Allocate(CCWinPos.Width, CCWinPos.Height, Bits);
        ZeroMemory(Bits, CCWinPos.Width * CCWinPos.Height * 4);
        Initial.Present(CCWnd, CCWinPos, 255);
      finally
        Initial.Release;
      end;
    except
      on E: Exception do begin
        LogEvent(E.Message, logError);
        DestroyWindow(CCWnd);
        CCWnd := 0;
      end;
    end;
  end;
end;

procedure TfrmControl.DrainFrames;
var
  Frame: TRenderUnit;
begin
  if not Assigned(UpdateQueue) then Exit;
  UpdateQueueMutex.Acquire;
  try
    while UpdateQueue.Count > 0 do begin
      Frame := UpdateQueue.Dequeue;
      Frame.Release;
    end;
  finally
    UpdateQueueMutex.Release;
  end;
end;

procedure TfrmControl.StartThreads;
const
  FrameBudget = 256 * 1024 * 1024;
var
  Depth: Integer;
  FrameBytes: Int64;
begin
  if not SysReady or FClosing then Exit;
  if FStopping or Assigned(DThread) or Assigned(RThread) or Assigned(UThread) then begin
    if not FStopping and Assigned(DThread) and not DThread.Finished and
       Assigned(RThread) and not RThread.Finished and
       Assigned(UThread) and not UThread.Finished then Exit;
    TerminateThreads;
    if not FinishThreads then Exit;
  end;
  DrainFrames;
  FrameBytes := Int64(CCWinPos.Width) * CCWinPos.Height * 4;
  if (CCWinPos.Width <= 0) or (CCWinPos.Height <= 0) or
     (FrameBytes > FrameBudget div 2) then begin
    LogEvent('窗口尺寸超出帧缓冲区限制', logError);
    Exit;
  end;
  Depth := EnsureRange(EnsureRange(frmConfig.IntegerItems['Display.BufferLength'], 0, 6000) *
    EnsureRange(frmConfig.IntegerItems['Display.ReferenceFPS'], 1, 1000) div 1000, 2, 4);
  // One additional bitmap can be in the presenter while the queue refills.
  Depth := Min(Depth, Integer(FrameBudget div FrameBytes) - 1);
  LogEvent(Format('帧缓冲区长度 %d', [Depth]));
  UpdateQueue.Capacity := Depth;
  UpdateLockEvent.SetEvent;
  BtnFreezing.Caption := '冻结显示(&Z)';
  btnEscAll.Caption := '紧急屏蔽(&N)';
  ShowWindow(CCWnd, SW_SHOWNOACTIVATE);
  try
    // Reserve one extra semaphore count for the shutdown wake-up.
    RenderSpaceS := TSemaphore.Create(nil, Depth, Depth + 1, '');
    UpdateS := TSemaphore.Create(nil, 0, Depth + 1, '');
    DThread := TDispatchThread.Create(
      EnsureRange(frmConfig.IntegerItems['Pool.DispatchSince'], 0, 600) * 1000, 300,
      EnsureRange(frmConfig.IntegerItems['Pool.DispatchCycle'], 1, 1000), CommentPool, LiveCommentPool);
    RThread := TRenderThread.Create(CCWinPos.Width, CCWinPos.Height, LiveCommentPool, UpdateQueue);
    UThread := TUpdateThread.Create(CCWnd, CCWinPos, UpdateQueue);
    UpdateCaption;
    UThread.Start;
    RThread.Start;
    DThread.Start;
  except
    TerminateThreads;
    FinishThreads;
    raise;
  end;
end;

function TfrmControl.SubmitJob(Action: THTTPAction; ID: Int64; const ImageKey: string): Boolean;
begin
  if FStopping or FClosing then Exit(False);
  if Action in [MessageList, MessageDone] then begin
    if not Assigned(FMessageWorker) then begin
      FMessageWorker := THTTPMsgWorker.Create;
      FMessageWorker.Start;
    end;
    Result := FMessageWorker.Submit(Action, ID);
  end
  else begin
    if not Assigned(FImageWorker) then begin
      FImageWorker := THTTPImageWorker.Create;
      FImageWorker.Start;
    end;
    Result := FImageWorker.Submit(Action, ID, ImageKey);
  end;
end;

procedure TfrmControl.TerminateThreads;
begin
  if FStopping then Exit;
  FStopping := True;
  if Assigned(DThread) then DThread.Terminate;
  if Assigned(RThread) then RThread.Terminate;
  if Assigned(UThread) then UThread.Terminate;
  if Assigned(HThread) then HThread.Terminate;
  if Assigned(FImageWorker) then FImageWorker.Terminate;
  if Assigned(FMessageWorker) then FMessageWorker.Terminate;
  if Assigned(TCPThread) then TCPThread.Terminate;
  DispatchEvent.SetEvent;
  RenderWake.SetEvent;
  UpdateLockEvent.SetEvent;
  if Assigned(UpdateS) then UpdateS.Release;
  if Assigned(RenderSpaceS) then RenderSpaceS.Release;
end;

function WaitForWorker(Worker: TThread): Boolean;
var
  Deadline: UInt64;
  Msg: TMsg;
begin
  if not Assigned(Worker) then Exit(True);
  if Worker.Suspended then Worker.Start;
  Deadline := GetTickCount64 + 15000;
  while WaitForSingleObject(Worker.Handle, 0) = WAIT_TIMEOUT do begin
    // Deliver synchronous window messages as well as Delphi callbacks.
    PeekMessage(Msg, 0, 0, 0, PM_NOREMOVE);
    CheckSynchronize(10);
    if GetTickCount64 >= Deadline then begin
      frmLog.LogAdd('等待线程超时 ' + Worker.ClassName, '控制', logWarning);
      Exit(False);
    end;
  end;
  TThread.RemoveQueuedEvents(Worker);
  Result := True;
end;

function TfrmControl.FinishThreads(Wait: Boolean): Boolean;
var
  Workers: TArray<TThread>;
  Worker: TThread;
  Item: TLiveComment;
begin
  Workers := TArray<TThread>.Create(DThread, RThread, UThread, HThread, TCPThread,
    FImageWorker, FMessageWorker);
  // A timer retry must never pump messages or wait for a pending OS call.
  if not Wait then
    for Worker in Workers do
      if Assigned(Worker) and (not Worker.Finished or
         (WaitForSingleObject(Worker.Handle, 0) <> WAIT_OBJECT_0)) then Exit(False);
  for Worker in Workers do
    if not WaitForWorker(Worker) then Exit(False);
  Result := True;
  FreeAndNil(DThread);
  FreeAndNil(RThread);
  FreeAndNil(UThread);
  FreeAndNil(HThread);
  FreeAndNil(TCPThread);
  FreeAndNil(FImageWorker);
  FreeAndNil(FMessageWorker);
  if not FClosing then begin
    frmImageManager.ActionLoadListOKExecute(Self);
    frmMessages.NotifyListCompleted;
  end;
  DrainFrames;
  FreeAndNil(RenderSpaceS);
  FreeAndNil(UpdateS);
  if Assigned(LiveCommentPool) then begin
    for Item in LiveCommentPool do begin
      Item.Body.Status := Removed;
      if not FClosing then UpdateListView(Item.Body.ID);
    end;
    LiveCommentPool.Clear;
  end;
  FStopping := False;
end;

procedure TfrmControl.FormCreate(Sender: TObject);
var
  Key : Word;
  Shift : TShiftState;
  m_timezone : TIME_ZONE_INFORMATION;
begin
  LogEvent('主窗体开始加载');
  ScreenWidth := GetSystemMetrics(SM_CXSCREEN);
  ScreenHeight := GetSystemMetrics(SM_CYSCREEN);
  LogEvent(Format('获取屏幕大小 %u*%u',[ScreenWidth,ScreenHeight]));
  //Init Interface
  StatusBar.Panels[0].Width := Width - 610;
  StatusBar.Panels[2].Text := '显示/总共 0/0';
  //Set Variable & UI
  CCWindowShow := False;
  CCWindowWorking := False;
  Networking := False;
  Fetching := False;
  Freezing := False;
  AddOCWorking := False;
  CurrListIndex := 0;
  ClearedItemCount := 0;
  XMLDelay := 0;
  ListViewOffset := 0;
  //Set Internal Time as System Time
  InternalTime := Time();
  InternalTimeOffset := 0;
  //Set Timezone
  GetTimeZoneInformation(m_timezone);
  TimeZoneBias := m_timezone.Bias * 60;
  LogEvent(Format('获取时区偏移 %d',[TimeZoneBias]));
  //Fetch Font List
  cobNetCFontName.Items.AddStrings(Screen.Fonts);
  cobOfficialCFontName.Items.AddStrings(Screen.Fonts);
  //Load Settings
  TImageComment.ImageDir := APP_DIR + 'images\';
  ForceDirectories(TImageComment.ImageDir);
  LogEvent('图片缓存位置: ' + TImageComment.ImageDir);
  LoadSetting(); // Call After APP_DIR
  LogEvent('初始化配置');
  ReloadControls();
  //Set Path
  SaveDialog.InitialDir := APP_DIR;
  //Register Hotkey
  try
    ShortCutToKey(EditDispatchKey.HotKey,Key,Shift);
    DispatchKey := GlobalAddAtom('RTCCDispatchHotkey');
    RegisterHotKey(handle,DispatchKey,ShiftStateToInt(Shift),Key);
    LogEvent('注册快捷键');
  except
    LogEvent('快捷键设置失败', logException);
  end;
  TrayIcon.Hint := Caption;
  //Pools
  CommentPool := TCommentCollection.Create(True);
  LiveCommentPool := TLiveCommentCollection.Create(True);
  UpdateQueue := TRenderUnitQueue.Create();
  LogEvent('创建弹幕池和临时空间');
  CreateCommentWindow;
  if CCWnd = 0 then begin
    LogEvent('弹幕窗口创建失败', logError);
    Application.MessageBox('弹幕窗体创建失败，将无法正常工作。','启动异常',MB_ICONERROR);
  end
  else begin
    LogEvent('创建弹幕窗体完成');
    SysReady := True;
    // Thread
    StartThreads;
    //Notify Complete
    LogEvent('初始化完毕');
    StatusBar.Panels[0].Text := '控制台初始化完毕';
  end;
  //StatValueList.InsertRow('','0',True);
  Self.Show;
  if AutoStart then begin
    LogEvent('自动启动通信');
    btnNetStart.Click;
  end;
 end;

procedure TfrmControl.FormDestroy(Sender: TObject);
begin
  FClosing := True;
  SysReady := False;
  TimerGeneral.Enabled := False;
  IdUDPServerCCRecv.Active := False;
  UnRegisterHotKey(Handle, DispatchKey);
  GlobalDeleteAtom(DispatchKey);
  TerminateThreads;
  // Destruction cannot be cancelled. Keep pumping if an OS call is still pending.
  while not FinishThreads do CheckSynchronize(10);
  FreeAndNil(LiveCommentPool);
  FreeAndNil(CommentPool);
  FreeAndNil(UpdateQueue);
  if CCWnd > 0 then DestroyWindow(CCWnd);
end;

procedure TfrmControl.btnCCWorkClick(Sender: TObject);
begin
  if frmDemo.Visible then begin
    frmDemo.Hide;
    UpdateCaption;
    btnCCWork.Caption := '测试窗口(&W)';
  end
  else begin
    frmDemo.Show;
    btnCCWork.Caption := '确认位置(&W)';
  end;
end;

procedure TfrmControl.FormResize(Sender: TObject);
begin
  StatusBar.Panels[0].Width := Width - 610;
end;

procedure TfrmControl.TimerGeneralTimer(Sender: TObject);
var
  TimeNow: TTime;
  HRunning, DRunning, RRunning, URunning: Boolean;
  str: string;
begin
  if FClosing then Exit;
  if FStopping then begin
    FinishThreads(False);
    Exit;
  end;

  {case grpTiming.ItemIndex of
    0: InternalTime := Time();
    1,2: if not Freezing then InternalTime := InternalTime + TimerGeneral.Interval / 86400000;
  end;
  if RemoteTime <> 0 then RemoteTime := RemoteTime + TimerGeneral.Interval / 86400000;}
  HRunning := False;
  DRunning := False;
  RRunning := False;
  URunning := False;

  if Networking and (((CommMode = 2) and Assigned(TCPThread) and TCPThread.Finished) or
     ((CommMode = 1) and Assigned(HThread) and HThread.Finished)) then
    btnNetStartClick(Self);
  TimeNow := Time();
  if CommentPool.Count > 0 then begin
    StatusBar.Panels[1].Text := Format('弹幕数 %u',[CommentPool.Last.ID]);
    StatusBar.Panels[2].Text := Format('最近弹幕 %s',[TimeToStr(CommentPool.Last.Time)]);
  end
  else begin
    StatusBar.Panels[1].Text := '无弹幕';
    StatusBar.Panels[2].Text := '-';
  end;

  StatusBar.Panels[3].Text := '调度 '+TimeToStr(TimeNow);
  StatusBar.Panels[5].Text := '本地 '+TimeToStr(TimeNow);
  // STAT
  if Assigned(HThread) and HThread.Started and not HThread.Finished and (HThread.ReqCount > 0) then begin
    HRunning := True;
    with HThread do begin
      StatusBar.Panels[4].Text := '远程 ' + TimeToStr(TimeNow - ServerTimeOffset / 86400000);
      StatValueList.Values['HTTP已请求'] := IntToStr(ReqCount);
      StatValueList.Values['HTTP连超时'] := IntToStr(ReqConnTCCount);
      StatValueList.Values['HTTP读超时'] := IntToStr(ReqReadTCCount);
      StatValueList.Values['HTTP被关闭'] := IntToStr(ReqClosedCount);
      StatValueList.Values['HTTP错误'] := IntToStr(ReqErrCount);
      if ReqTotalMS = 0 then str := '-' else str := Format('%.2f/s',[ReqCount * 1000 / ReqTotalMS]);
      StatValueList.Values['HTTP吞吐量'] := str;
      StatValueList.Values['HTTP用时'] := Format('%.3f s',[ReqLastMS / 1000]);
    end;
  end;
  if Assigned(DThread) and DThread.Started and not DThread.Finished then begin
    DRunning := True;
  end;
  if Assigned(RThread) and RThread.Started and not RThread.Finished then begin
    RRunning := True;
    with RThread do begin
      StatValueList.Values['已绘制帧'] := IntToStr(FramesCount);
      StatValueList.Values['已绘制秒'] := Format('%.3f',[RenderMS / 1000]);
      if RenderMS = 0 then str := '-' else str := Format('%.3fFPS',[FramesCount / (RenderMS / 1000)]);
      StatValueList.Values['绘制帧率'] := str;
      StatValueList.Values['绘制开销'] := IntToStr(OverheadMS);
      //StatValueList.Values['绘制队列满'] := IntToStr(QueueFullCount);
      StatValueList.Values['满屏限制'] := IntToStr(ScreenFullCount);
      StatValueList.Values['同屏峰值'] := IntToStr(MaxBufferCount);
    end;
  end;
  if Assigned(UThread) and UThread.Started and not UThread.Finished then begin
    URunning := True;
    with UThread do begin
      StatValueList.Values['已显示帧'] := IntToStr(SCount);
      StatValueList.Values['已显示秒'] := Format('%.3f',[SElaspedMS / 1000]);
      if SElaspedMS = 0 then str := '-' else str := Format('%.3fFPS',[SCount / (SElaspedMS / 1000)]);
      StatValueList.Values['显示帧率'] := str;
      StatValueList.Values['帧率过高'] := IntToStr(WOverFPS);
      StatValueList.Values['更新下限'] := IntToStr(WOverMin);
      StatValueList.Values['更新上限'] := IntToStr(WOverMax);
    end;
  end;
  StatusBar.Panels[0].Text := Format('线程状态: 调度 %s | 绘制 %s | 显示 %s | HTTP %s',[
    IfThen(DRunning,'运行','停止'),
    IfThen(RRunning,'运行','停止'),
    IfThen(URunning,'运行','停止'),
    IfThen(HRunning,'运行','停止')]);
end;

procedure TfrmControl.TrayIconClick(Sender: TObject);
begin
  ShowWindow(Self.Handle, SW_NORMAL);
  SetForegroundWindow(Self.Handle);
end;

procedure TfrmControl.UpdateCaption;
begin
  if Assigned(RThread) then begin
    GraphicSharedMutex.Acquire;
    try
      RThread.MTitleText := MTitleText;
      RThread.MTitleTop := MTitleTop;
      RThread.MTitleLeft := MTitleLeft;
      RThread.MTitleFontName := MTitleFontName;
      RThread.MTitleFontSize := MTitleFontSize;
      RThread.MTitleFontColor := MTitleFontColor;
      RThread.MDoUpdate := True;
      RenderWake.SetEvent;
    finally
      GraphicSharedMutex.Release;
    end;
  end;
end;

procedure TfrmControl.btnSetFixedLabelClick(Sender: TObject);
begin
  MTitleFontName := OfficialFontName;
  MTitleFontSize := OfficialFontSize;
  MTitleFontColor := OfficialFontColor;
  if frmDemo.Visible then begin
    with frmDemo.TestLabel do begin
      Caption := MTitleText;
      Font.Name := OfficialFontName;
      Font.Size := Floor(OfficialFontSize);
      Font.Color := cobOfficialCFontColor.Brush.Color;
    end;
  end;
  UpdateCaption;
end;

procedure TfrmControl.btnSetLabelTextClick(Sender: TObject);
begin
  MTitleText := editOfficialComment.Text;
  UpdateCaption;
end;

procedure TfrmControl.ButtonStartThreadsClick(Sender: TObject);
begin
  StartThreads;
end;

procedure TfrmControl.ButtonTerminateThreadClick(Sender: TObject);
begin
  if Networking then btnNetStart.Click;
  TerminateThreads;
  FinishThreads;
end;

procedure TfrmControl.btnOpenFilterClick(Sender: TObject);
begin
  frmWordList.Show;
end;

procedure TfrmControl.BtnReloadCfgClick(Sender: TObject);
begin
  LoadSetting;
  ReloadControls;
end;

procedure TfrmControl.btnEscAllClick(Sender: TObject);
var
  Escaped: Boolean;
begin
  if not Assigned(UThread) then Exit;
  GraphicSharedMutex.Acquire;
  try
    Escaped := not UThread.MEscape;
    UThread.MEscape := Escaped;
  finally
    GraphicSharedMutex.Release;
  end;
  // Hide immediately even if a frozen/idle presenter has no new frame.
  if Escaped then begin
    ShowWindow(CCWnd, SW_HIDE);
    btnEscAll.Caption := '解除屏蔽(&N)';
  end
  else begin
    ShowWindow(CCWnd, SW_SHOWNOACTIVATE);
    btnEscAll.Caption := '紧急屏蔽(&N)';
  end;
  UpdateCaption;
end;

procedure TfrmControl.btnExitClick(Sender: TObject);
begin
  // Unloading
  Self.Close;
end;

procedure TfrmControl.cobNetCFontColorMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  ColorDialog.Color := cobNetCFontColor.Brush.Color;
  if ColorDialog.Execute then begin
    cobNetCFontColor.Brush.Color := ColorDialog.Color;
    if frmDemo.Visible then frmDemo.NetCDemo.Font.Color := ColorDialog.Color;    
    NetDefaultFontColor := ColorToAlphaColor(ColorDialog.Color, NetDefaultOpacity);
  end;
end;

procedure TfrmControl.cobOfficialCFontColorMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  ColorDialog.Color := cobOfficialCFontColor.Brush.Color;
  if ColorDialog.Execute then begin
    cobOfficialCFontColor.Brush.Color := ColorDialog.Color;
    if frmDemo.Visible then frmDemo.OfficialCDemo.Font.Color := ColorDialog.Color;
    OfficialFontColor := ColorToAlphaColor(ColorDialog.Color, OfficialOpacity);
  end;
end;

procedure TfrmControl.btnOfficialSendClick(Sender: TObject);
var
  Content: string;
  Effect: TCommentEffect;
  Format: TCommentFormat;
begin
  Content := TrimRight(editOfficialComment.Text);
  if Length(Content) = 0 then Exit;
  editOfficialComment.Clear;
  if frmWordList.Hexied(Content) then begin
    if Application.MessageBox('检测到敏感词，继续吗？','警告',MB_ICONQUESTION + MB_YESNO) = IDNO then begin
      editOfficialComment.SetFocus;
      Exit;
    end;
  end;

  Effect := Default(TCommentEffect);
  case grpSpecialEffects.ItemIndex of
    0: Effect.Display := Scroll;
    1: Effect.Display := UpperFixed;
    2: Effect.Display := LowerFixed;
  end;
  Effect.StayTime := OfficialDuration;
  Effect.RepeatCount := IfThen(Boolean(Effect.Display = Scroll),StrToInt(editOfficialCommentPara.Text),1);

  Format.DefaultName := False;
  Format.DefaultSize := False;
  Format.DefaultColor := False;
  Format.DefaultStyle := False;
  Format.FontName := OfficialFontName;
  Format.FontSize := OfficialFontSize;
  Format.FontColor := OfficialFontColor; // TColor To TAlphaColor
  Format.FontStyle := OfficialFontStyle;
  {Format.FontColor := Color or $FF000000; // TColor To TAlphaColor
  Format.FontStyle := IfThen(fsBold in Style,1,0);}

  AppendConsoleComment(Content,Effect,Format);

  editOfficialComment.SetFocus;
end;

procedure TfrmControl.btnLoadCommentClick(Sender: TObject);
begin
  //frmLoadXML.Show();
  //frmLoadXML.Test;
end;

procedure TfrmControl.BtnLogShowClick(Sender: TObject);
begin
  if not frmLog.Visible then frmLog.Show;
end;

procedure TfrmControl.BtnMessageWindowClick(Sender: TObject);
begin
  frmMessages.Show;
end;

procedure TfrmControl.btnSaveCommentClick(Sender: TObject);
{var
  XMLDoc : TXMLDocument;
  DocIntf : IXMLDocument;
  RootNode, CNode : IXMLNode;
  i : Integer;}
begin
  {if SaveDialog.Execute then begin
    XMLDoc := TXMLDocument.Create(nil);
    try
      DocIntf := XMLDoc;
      try
        XMLDoc.Active := true;
        XMLDoc.Encoding := 'utf-8';
        XMLDoc.Options := XMLDoc.Options + [doNodeAutoIndent];
        RootNode := XMLDoc.AddChild('Namiko');
        for i := 0 to CommentPool.Count - 1 do begin
          CNode := RootNode.AddChild('comment');
          // Read CommentPool instead
          with ListComments.Items.Item[i].SubItems do begin
            CNode.AddChild('time').Text := Strings[T_LTIME];
            CNode.AddChild('content').Text := Strings[T_TEXT];
            CNode.AddChild('format').Text := Strings[T_FORMAT];
            CNode.AddChild('repeat').Text := Strings[T_CYCLE];
            CNode.AddChild('duration').Text := Strings[T_OCTIME];
            CNode.AddChild('data').Text := Strings[T_STATUS];
          end;
        end;
        XMLDoc.SaveToFile(SaveDialog.FileName);
      except
        LogEvent('XML弹幕保存异常：%s' + );
        DocIntf := nil;
      end;
    finally
      XMLDoc.Free;
    end;
  end;}
end;

procedure TfrmControl.LogEvent(Info: string; Level: TLogType = logInfo);
begin
  frmLog.LogAdd(Info, '控制', Level);
end;

procedure TfrmControl.RadioGroupModesClick(Sender: TObject);
begin
  case RadioGroupModes.ItemIndex of
    0: begin
      editNetPort.Enabled := True;
      editNetHost.Enabled := False;
      editNetTCP.Enabled := False;
    end;
    1: begin
      editNetPort.Enabled := False;
      editNetHost.Enabled := True;
      editNetTCP.Enabled := False;
    end;
    2: begin
      editNetPort.Enabled := False;
      editNetHost.Enabled := False;
      editNetTCP.Enabled := True;
    end;
  end;
  CommMode := RadioGroupModes.ItemIndex;
end;

procedure TfrmControl.SafeFontName(var FontName: string; Fallback: string);
begin
  LogEvent(Format('FONT TEST %s: %d', [FontName, Screen.Fonts.IndexOf(FontName)]), logDebug);
  if Screen.Fonts.IndexOf(FontName) = -1 then begin
    LogEvent(Format('字体丢失：%s，使用%s替代', [FontName, Fallback]), logWarning);
    FontName := Fallback;
  end;
end;

procedure TfrmControl.LoadSetting();
var
  TargetMonitor: TMonitor;
begin
  with frmConfig do begin
    NetDefaultFontName := StringItems['NetComment.FontName'];
    NetDefaultFontSize := EnsureRange(IntegerItems['NetComment.FontSize'], 8, 256);
    NetDefaultFontColor := ParseAlphaColor(StringItems['NetComment.FontColor'], TAlphaColors.Green);
    NetDefaultFontStyle := IntegerItems['NetComment.FontStyle'];
    NetDefaultDuration := IntegerItems['NetComment.Duration'];
    NetDefaultOpacity := IntegerItems['NetComment.Opacity'];
    NetDelayDuration := IntegerItems['Pool.NetDelay'];
    SafeFontName(NetDefaultFontName, 'Arial');

    OfficialFontName := StringItems['OfficialComment.FontName'];
    OfficialFontSize := EnsureRange(IntegerItems['OfficialComment.FontSize'], 8, 256);
    OfficialFontColor := ParseAlphaColor(StringItems['OfficialComment.FontColor'], TAlphaColors.Blue);
    OfficialFontStyle := IntegerItems['OfficialComment.FontStyle'];
    OfficialDuration := IntegerItems['OfficialComment.Duration'];
    OfficialOpacity := IntegerItems['OfficialComment.Opacity'];
    SafeFontName(OfficialFontName, 'Arial');

    CommMode := IntegerItems['Connection.Mode'];
    CommUDPPort := IntegerItems['Connection.Port'];
    try
      NetPassword := UncrypKey(StringItems['Connection.Key'],KEY);
    except
      NetPassword := '233-614-789-998';
      LogEvent('通信密码无效，请重新设定', logWarning);
    end;
    editNetHost.Text := StringItems['Connection.Host'];
    editNetTCP.Text := StringItems['Connection.TCP'];
    AutoStart := BooleanItems['Connection.AutoStart'];

    if BooleanItems['Display.AutoMonitor'] then begin
      TargetMonitor := Screen.Monitors[Screen.MonitorCount - 1];
      CCWinPos := TRect.Create(Point(TargetMonitor.Left, TargetMonitor.Top),
        TargetMonitor.Width, IntegerItems['Display.WorkWindowHeight']);
    end
    else
      CCWinPos := TRect.Create(Point(IntegerItems['Display.WorkWindowLeft'],
        IntegerItems['Display.WorkWindowTop']), IntegerItems['Display.WorkWindowWidth'],
        IntegerItems['Display.WorkWindowHeight']);

    MTitleText := ReplaceStr(StringItems['Title.Text'], '\r\n', #13#10);
    MTitleLeft := IntegerItems['Title.Left'];
    MTitleTop := IntegerItems['Title.Top'];
    MTitleFontName := StringItems['Title.FontName'];
    MTitleFontSize := EnsureRange(IntegerItems['Title.FontSize'], 8, 256);
    MTitleFontColor := ParseAlphaColor(StringItems['Title.FontColor'], TAlphaColors.Red);
    SafeFontName(MTitleFontName, 'Arial');
  end;
end;

procedure TfrmControl.ReloadControls;
begin
  cobNetCFontName.ItemIndex := cobNetCFontName.Items.IndexOf(NetDefaultFontName);
  cobNetCFontSize.Text := FloatToStr(NetDefaultFontSize);
  cobNetCFontColor.Brush.Color := AlphaColorToColor(NetDefaultFontColor);
  if NetDefaultFontStyle and 1 = 1 then
    cobNetCFontBold.Checked := True
  else
    cobNetCFontBold.Checked := False;
  editStdShowTime.Text := IntToStr(NetDefaultDuration);
  edtNetDelay.Text := IntToStr(NetDelayDuration);

  cobOfficialCFontName.ItemIndex := cobOfficialCFontName.Items.IndexOf(OfficialFontName);
  cobOfficialCFontSize.Text := FloatToStr(OfficialFontSize);
  cobOfficialCFontColor.Brush.Color := AlphaColorToColor(OfficialFontColor);
  if OfficialFontStyle and 1 = 1 then
    cobOfficialCFontBold.Checked := True
  else
    cobOfficialCFontBold.Checked := False;
  editOfficialCommentDuration.Text := IntToStr(OfficialDuration);

  RadioGroupModes.ItemIndex := CommMode;
  editNetPort.Text := IntToStr(CommUDPPort);
  //editNetHost.Text already assigned
  editNetPassword.Text := NetPassword;
  chkAutoStartNet.Checked := AutoStart;
  frmImage.Init;
end;

procedure TfrmControl.SaveSetting();
begin
  with frmConfig do begin
    StringItems['NetComment.FontName'] := NetDefaultFontName;
    IntegerItems['NetComment.FontSize'] := Floor(NetDefaultFontSize);
    StringItems['NetComment.FontColor'] := AlphaColorToString(NetDefaultFontColor);
    IntegerItems['NetComment.FontStyle'] := NetDefaultFontStyle;
    IntegerItems['NetComment.Duration'] := NetDefaultDuration;
    IntegerItems['Pool.NetDelay'] := NetDelayDuration;

    StringItems['OfficialComment.FontName'] := OfficialFontName;
    IntegerItems['OfficialComment.FontSize'] := Floor(OfficialFontSize);
    StringItems['OfficialComment.FontColor'] := AlphaColorToString(OfficialFontColor);
    IntegerItems['OfficialComment.FontStyle'] := OfficialFontStyle;
    IntegerItems['OfficialComment.Duration'] := OfficialDuration;

    IntegerItems['Connection.Mode'] := CommMode;
    IntegerItems['Connection.Port'] := CommUDPPort;
    StringItems['Connection.Key'] := EncrypKey(NetPassword,KEY);
    StringItems['Connection.Host'] := editNetHost.Text;
    BooleanItems['Connection.AutoStart'] := AutoStart;
    StringItems['Connection.TCP'] := editNetTCP.Text;

    IntegerItems['Display.WorkWindowLeft'] := CCWinPos.Left;
    IntegerItems['Display.WorkWindowTop'] := CCWinPos.Top;
    IntegerItems['Display.WorkWindowWidth'] := CCWinPos.Width;
    IntegerItems['Display.WorkWindowHeight'] := CCWinPos.Height;

    StringItems['Title.Text'] := ReplaceStr(MTitleText, #13#10, '\r\n');
    IntegerItems['Title.Left'] := MTitleLeft;
    IntegerItems['Title.Top'] := MTitleTop;
    StringItems['Title.FontName'] := MTitleFontName;
    IntegerItems['Title.FontSize'] := Floor(MTitleFontSize);
    StringItems['Title.FontColor'] := AlphaColorToString(MTitleFontColor);

    Save;
  end;
end;

function EncrypKey(Src:string; Key:string): string;
var
  KeyLen,KeyPos: Integer;
  offset: Integer;
  dest: string;
  SrcPos,SrcAsc,Range: Integer;
begin
  KeyLen := Length(Key);
  if KeyLen = 0 then Key := '233acgrid998';
  KeyPos := 0;
  Range := 256;

  Randomize;
  offset := Random(Range);
  dest := format('%1.2x',[offset]);
  for SrcPos := 1 to Length(Src) do begin
    SrcAsc := (Ord(Src[SrcPos]) + offset) mod 255;
    if KeyPos < KeyLen then KeyPos := KeyPos + 1 else KeyPos:=1;
    SrcAsc := SrcAsc xor Ord(Key[KeyPos]);
    dest := dest + format('%1.2x',[SrcAsc]);
    offset := SrcAsc;
  end;
  Result := dest;
end;

function UncrypKey(Src:string; Key:string): string;
var
  KeyLen,KeyPos: Integer;
  offset: Integer;
  dest: string;
  SrcPos,SrcAsc,TmpSrcAsc: Integer;
begin
  KeyLen := Length(Key);
  if KeyLen = 0 then key := '233acgrid998';
  KeyPos := 0;
  offset := StrToInt('$'+ Copy(src,1,2));
  SrcPos := 3;
  repeat
    SrcAsc := StrToInt('$'+ Copy(src,SrcPos,2));
    if KeyPos < KeyLen then KeyPos := KeyPos + 1 else KeyPos := 1;
    TmpSrcAsc := SrcAsc xor Ord(Key[KeyPos]);
    if TmpSrcAsc <= offset then
      TmpSrcAsc := 255 + TmpSrcAsc - offset
    else
      TmpSrcAsc := TmpSrcAsc - offset;
    dest := dest + chr(TmpSrcAsc);
    offset := srcAsc;
    SrcPos := SrcPos + 2;
  until SrcPos >= Length(Src);
  Result := Dest;
end;

procedure TfrmControl.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  SaveSetting;
  SysReady := False;
  frmConfig.Close;
  frmLog.Close;
end;

procedure TfrmControl.FormCloseQuery(Sender: TObject;
  var CanClose: Boolean);
begin
  {$IFNDEF DEBUG}
  CanClose := Boolean(Application.MessageBox('确认?','退出',MB_ICONQUESTION + MB_YESNO) = IDYES);
  {$ENDIF}
  if not CanClose then Exit;
  FClosing := True;
  if Networking then btnNetStart.Click;
  IdUDPServerCCRecv.Active := False;
  TerminateThreads;
  CanClose := FinishThreads;
  if not CanClose then FClosing := False;
end;

procedure TfrmControl.btnHideCtrlClick(Sender: TObject);
begin
  SetWindowPos(Self.Handle,HWND_NOTOPMOST,Self.Left,Self.Top,Self.Width,Self.Height,SWP_NOACTIVATE);
  Self.Hide;
end;

procedure TfrmControl.EditDispatchKeyChange(Sender: TObject);
var
  Key : Word;
  Shift : TShiftState;
begin
  try
    UnRegisterHotKey(handle,DispatchKey);
    GlobalDeleteAtom(DispatchKey);
    ShortCutToKey(EditDispatchKey.HotKey,Key,Shift);
    DispatchKey := GlobalAddAtom('RTCCDispatchHotkey');
    RegisterHotKey(handle,DispatchKey,ShiftStateToInt(Shift),Key);
  except on E: Exception do
    LogEvent('快捷键设置失败: '+E.Message, logException);
  end;
end;

procedure TfrmControl.WMHotKey(var Msg : TWMHotKey);  //HOTKEY DISPATCHER
begin
  if Msg.HotKey = DispatchKey then begin
    frmControl.Left := 0;
    frmControl.Show;
  end;
end;

function ShiftStateToInt(Shift: TShiftState): Cardinal;
begin
  Result := 0;
  if ssShift in Shift then Result := Result + MOD_SHIFT;
  if ssAlt in Shift then Result := Result + MOD_ALT;
  if ssCtrl	in Shift then Result := Result + MOD_CONTROL;
end;

procedure TfrmControl.editNetPasswordChange(Sender: TObject);
begin
  SharedConfigurationMutex.Acquire;
  try
    NetPassword := editNetPassword.Text;
  finally
    SharedConfigurationMutex.Release;
  end;
end;

procedure TfrmControl.editNetPortChange(Sender: TObject);
var
  Port : Integer;
begin
  Port := StrToIntDef(editNetPort.Text,65536);
  if (Port <= 0) or (Port > 65535) then begin
    editNetPort.Text := '9233';
    Application.MessageBox('端口号范围：1-65535。','错误',MB_ICONEXCLAMATION);
  end
  else
    CommUDPPort := Port;
end;

procedure TfrmControl.editOfficialCommentDurationChange(Sender: TObject);
begin
  OfficialDuration := StrToIntDef(editOfficialCommentDuration.Text, 5000);
end;

procedure TfrmControl.editOfficialCommentKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (Shift = [ssCtrl]) then begin
    Key := 0;
    btnOfficialSend.Click;
  end;
end;

procedure TfrmControl.editOfficialCommentKeyPress(Sender: TObject;
  var Key: Char);
begin

  if (Key = #10) and (GetKeyState(VK_CONTROL) < 0) then begin
    Key := #0;
  end;
end;

procedure TfrmControl.cobNetCFontSizeKeyPress(Sender: TObject;
  var Key: Char);
begin
  if not CharInSet(Key,['0'..'9', #8, #13, #27]) then Key := #0;
end;

procedure TfrmControl.cobOfficialCFontSizeKeyPress(Sender: TObject;
  var Key: Char);
begin
  if not CharInSet(Key,['0'..'9', #8, #13, #27]) then Key := #0;
end;

procedure TfrmControl.editTimingInvChange(Sender: TObject);
begin
  //frmComment.TimerMoving.Interval := StrToIntDef(editTimingInv.Text,50);
end;

procedure TfrmControl.EdtNetDelayChange(Sender: TObject);
begin
  NetDelayDuration := StrToIntDef(EdtNetDelay.Text, 3000);
end;

procedure TfrmControl.editStdShowTimeChange(Sender: TObject);
begin
  NetDefaultDuration := StrToIntDef(EditStdShowTime.Text, 3000);
end;

procedure TfrmControl.btnNetStartClick(Sender: TObject);
begin
  if (FClosing or FStopping) and not Networking then Exit;
  if Networking then begin
    case RadioGroupModes.ItemIndex of
      0: begin
        IdUDPServerCCRecv.Active := False;
        RadioGroupModes.Enabled := True;
        editNetPort.Enabled := True;
        editNetHost.Enabled := True;
        editNetPassword.Enabled := True;
        LogEvent('UDP监听关闭，停止接收网络弹幕');
      end;
      1: begin
        if Assigned(HThread) then HThread.Terminate;
        RadioGroupModes.Enabled := True;
        editNetPassword.Enabled := True;
        editNetHost.Enabled := True;
        LogEvent('正在关闭HTTP抓取，停止接收网络弹幕');
        RemoteTime := 0;
      end;
      2: begin
        if Assigned(TCPThread) then TCPThread.Terminate;
        RadioGroupModes.Enabled := True;
        editNetTCP.Enabled := True;
        LogEvent('正在关闭TCP连接，停止接收网络弹幕');
      end;
    end;
    Networking := False;
    btnNetStart.Caption := '开始通信(&M)';
  end
  else begin
    case RadioGroupModes.ItemIndex of
      0: begin
        try
          IdUDPServerCCRecv.Active := False;
          IdUDPServerCCRecv.Bindings.Clear;

          with IdUDPServerCCRecv.Bindings.Add do begin
            IPVersion := Id_IPv4;
            IP := '0.0.0.0';
            Port := CommUDPPort;
          end;

          with IdUDPServerCCRecv.Bindings.Add do begin
            IPVersion := Id_IPv6;
            IP := '::';
            Port := CommUDPPort;
          end;

          IdUDPServerCCRecv.ThreadClass := TUDPHandleThread;
          IdUDPServerCCRecv.ThreadedEvent := True;
          IdUDPServerCCRecv.Active := True;
          Networking := True;
          btnNetStart.Caption := '停止通信(&M)';
          RadioGroupModes.Enabled := False;
          editNetPort.Enabled := False;
          editNetPassword.Enabled := False;
          LogEvent('UDP监听启动于端口 ' + editNetPort.Text);
        except on E: Exception do
          LogEvent('UDP启动异常：' + E.Message, logException);
        end;
      end;
      1: begin
        if Assigned(HThread) then begin
          if HThread.Finished then
            FreeAndNil(HThread)
          else begin
            LogEvent('HTTP线程尚未退出，无法启动。', logWarning);
            Exit;
          end;
        end;
        LogEvent('创建并启动HTTP线程');
        HThread := THTTPWorkerThread.Create(editNetHost.Text, NetPassword,
          {$IFDEF DEBUG}APP_DIR+'HTTP.log'{$ELSE}''{$ENDIF});
        HThread.Start;
        Networking := True;
        RadioGroupModes.Enabled := False;
        editNetPassword.Enabled := False;
        editNetHost.Enabled := False;
        btnNetStart.Caption := '停止通信(&M)';
      end;
      2: begin
        if Assigned(TCPThread) then begin
          if TCPThread.Finished then
            FreeAndNil(TCPThread)
          else begin
            LogEvent('TCP线程尚未退出，无法启动。', logWarning);
            Exit;
          end;
        end;
        LogEvent('创建并启动TCP线程');
        TCPThread := TCPClientThread.Create(editNetTCP.Text);
        TCPThread.Start;
        Networking := True;
        RadioGroupModes.Enabled := False;
        editNetTCP.Enabled := False;
        btnNetStart.Caption := '停止通信(&M)';
      end;
      else begin
        LogEvent('未知模式。',logError);
      end;
    end;
  end;
end;

procedure TfrmControl.cobNetCFontNameChange(Sender: TObject);
begin
  NetDefaultFontName := cobNetCFontName.Items.Strings[cobNetCFontName.ItemIndex];
  if frmDemo.Visible then frmDemo.NetCDemo.Font.Name := NetDefaultFontName;
end;

procedure TfrmControl.cobNetCFontSizeChange(Sender: TObject);
var
  FontSize: Integer;
begin
  FontSize := EnsureRange(StrToIntDef(cobNetCFontSize.Text, 20), 8, 256);
  NetDefaultFontSize := FontSize.ToDouble;
  if frmDemo.Visible then frmDemo.NetCDemo.Font.Size := FontSize;
end;

procedure TfrmControl.cobNetCFontBoldClick(Sender: TObject);
begin
  if cobNetCFontBold.Checked then begin
    NetDefaultFontStyle := 1;
    if frmDemo.Visible then frmDemo.NetCDemo.Font.Style := [fsBold];
  end
  else begin
    NetDefaultFontStyle := 0;
    if frmDemo.Visible then frmDemo.NetCDemo.Font.Style := [];
  end;
end;

procedure TfrmControl.cobOfficialCFontNameChange(Sender: TObject);
begin
  OfficialFontName := cobOfficialCFontName.Items.Strings[cobOfficialCFontName.ItemIndex];
  if frmDemo.Visible then frmDemo.OfficialCDemo.Font.Name := OfficialFontName;
end;

procedure TfrmControl.cobOfficialCFontSizeChange(Sender: TObject);
var
  FontSize: Integer;
begin
  FontSize := EnsureRange(StrToIntDef(cobOfficialCFontSize.Text, 20), 8, 256);
  OfficialFontSize := FontSize.ToDouble;
  if frmDemo.Visible then frmDemo.OfficialCDemo.Font.Size := FontSize;
end;

procedure TfrmControl.cobOfficialCFontBoldClick(Sender: TObject);
begin
  if cobOfficialCFontBold.Checked then begin
    OfficialFontStyle := 1;
    if frmDemo.Visible then frmDemo.OfficialCDemo.Font.Style := [fsBold];
  end
  else begin
    OfficialFontStyle := 0;
    if frmDemo.Visible then frmDemo.OfficialCDemo.Font.Style := [];
  end;
end;

procedure TfrmControl.grpSpecialEffectsClick(Sender: TObject);
begin
  case grpSpecialEffects.ItemIndex of
    0 : editOfficialCommentPara.Enabled := True;
    1,2 : editOfficialCommentPara.Enabled := False;
  end;
  if editOfficialCommentPara.Enabled = False then editOfficialCommentPara.Text := '1';
end;

procedure TfrmControl.grpTimingClick(Sender: TObject);
begin
  case grpTiming.ItemIndex of
    0 : begin
      InternalTImeOffset := 0;
    end;
    1 : begin
      if RemoteTime <> 0 then InternalTimeOffset := RemoteTimeOffset else Application.MessageBox('远程时间未知','ERROR',MB_ICONEXCLAMATION);
    end;
    2 : begin
      InternalTimeOffset := StrToTimeDef(InputBox('更改时间轴','将内部时间修改为：   ',TimeToStr(Time())),Time())-Time();
    end;
  end;
end;

procedure TfrmControl.btnClearListClick(Sender: TObject);
begin
  Inc(ListViewOffset, ListComments.Items.Count);
  ListComments.Items.Clear;
end;

procedure TfrmControl.BtnConfigClick(Sender: TObject);
begin
  frmConfig.Show;
end;

procedure TfrmControl.BtnFreezingClick(Sender: TObject);
begin
  if UpdateLockEvent.IsSet then begin
    UpdateLockEvent.ResetEvent;
    BtnFreezing.Caption := '解除冻结(&Z)';
  end
  else begin
    UpdateLockEvent.SetEvent;
    BtnFreezing.Caption := '冻结显示(&Z)';
  end;
end;

procedure TfrmControl.ListCommentsDblClick(Sender: TObject);
begin
  if ListComments.SelCount > 0 then begin
    try
      editOfficialComment.Text := ListComments.Selected.SubItems.Strings[T_TEXT];
    except
      Exit;
    end;
  end;
end;

procedure TfrmControl.ListCommentsKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  CommentID: Integer;
  Item: TComment;
  Row: TListItem;
begin
  Row := ListComments.Selected;
  if (Key <> VK_Delete) or not Assigned(Row) or
     not TryStrToInt(Row.SubItems[T_ID], CommentID) then Exit;
  CommentPoolMutex.Acquire;
  try
    Item := FindCommentLocked(CommentID);
    if not Assigned(Item) then Exit;
    Item.Content := '';
    Item.Status := Removed;
  finally
    CommentPoolMutex.Release;
  end;
  Row.SubItems[T_TEXT] := '(已删除)';
  Row.Caption := '退';
end;

procedure TfrmControl.BtnImageWindowClick(Sender: TObject);
begin
  frmImageManager.Show;
end;

// Only VCL TColor is BGR. TAlphaColor, the INI values and GDI+ all use ARGB.
function ColorToAlphaColor(Color: TColor; Opacity: Byte): TAlphaColor;
var
  RGBColor: COLORREF;
begin
  RGBColor := ColorToRGB(Color);
  Result := MakeColor(GetRValue(RGBColor), GetGValue(RGBColor), GetBValue(RGBColor), Opacity);
end;

function ParseAlphaColor(const Text: string; Fallback: TAlphaColor): TAlphaColor;
var
  S: string;
  Color: Integer;
  Value: Int64;
begin
  S := Trim(Text);
  if IdentToColor(S, Color) then
    Exit(ColorToAlphaColor(TColor(Color), 255));

  // Normalize the RTL hex prefixes before looking up names. IdentToAlphaColor
  // can itself raise on a malformed 'x...' value.
  if (S <> '') and CharInSet(S[1], ['#', 'x', 'X']) then begin
    if (S[1] = '#') and (Length(S) <> 9) then S := ''
    else S[1] := '$';
  end;
  if IdentToAlphaColor('cla' + S, Color) or IdentToAlphaColor(S, Color) then
    Exit(TAlphaColor(Color));
  if TryStrToInt64(S, Value) and (Value >= Low(Integer)) and (Value <= High(Cardinal)) then
    Exit(TAlphaColor(Value));

  Result := Fallback;
  if Assigned(frmLog) then
    frmLog.LogAdd(Format('颜色值无效 "%s"，使用默认值 #%s', [Text, IntToHex(Fallback, 8)]),
      '配置', logWarning);
end;

initialization
  CoInitialize(nil);
  CommentPoolMutex := TCriticalSection.Create;
  SharedConfigurationMutex := TCriticalSection.Create;
  GraphicSharedMutex := TCriticalSection.Create;
  HexieMutex := TCriticalSection.Create;
  LiveCommentPoolMutex := TCriticalSection.Create;
  UpdateQueueMutex := TCriticalSection.Create;
  DispatchEvent := TEvent.Create(nil, False, False, '');
  RenderWake := TEvent.Create(nil, False, False, '');
  UpdateLockEvent := TLightweightEvent.Create;
  UpdateLockEvent.SetEvent;

finalization
  CommentPoolMutex.Free();
  SharedConfigurationMutex.Free();
  GraphicSharedMutex.Free();
  HexieMutex.Free;
  LiveCommentPoolMutex.Free();
  UpdateQueueMutex.Free();
  DispatchEvent.Free;
  RenderWake.Free;
  UpdateS.Free;
  RenderSpaceS.Free;
  UpdateLockEvent.Free;
  CoUninitialize();

end.
