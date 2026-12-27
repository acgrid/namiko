unit DispatchThread;

interface

uses
  System.Classes, System.SysUtils, System.SyncObjs, System.DateUtils,
  NamikoTypes;

type
  TDispatchThread = class(TThread)
    MDiscardBefore: Cardinal; // Discard comments older than N msec
    MAcceptAfter: Cardinal;   // Accept comments newer than N msec
    constructor Create(DiscardBefore, AcceptAfter, Cycle: Cardinal;
      RefMainPool: TCommentCollection; RefLivePool: TLiveCommentCollection);
  protected
    FCycle: Cardinal;
    FPoolTail: Integer;
    FMainPool: TCommentCollection;
    FLivePool: TLiveCommentCollection;
    procedure CheckPool(From: Integer; Till: Integer);
    procedure DoDispatch(AComment: TComment);
    procedure Execute; override;
    procedure NotifyStatusChanged(CommentID: Integer);
  end;

implementation

uses
  CtrlForm;

constructor TDispatchThread.Create(DiscardBefore, AcceptAfter, Cycle: Cardinal;
  RefMainPool: TCommentCollection; RefLivePool: TLiveCommentCollection);
begin
  inherited Create(True);
  MDiscardBefore := DiscardBefore;
  MAcceptAfter := AcceptAfter;
  FCycle := Cycle;
  FPoolTail := -1;
  if not Assigned(RefMainPool) then raise Exception.Create('RefMainPool is not initialized.');
  FMainPool := RefMainPool;
  if not Assigned(RefLivePool) then raise Exception.Create('RefLivePool is not initialized.');
  FLivePool := RefLivePool;
end;

procedure TDispatchThread.CheckPool(From: Integer; Till: Integer);
var
  I, ChangedID: Integer;
  Item: TComment;
  TimeNow: TDateTime;
begin
  TimeNow := Now;
  for I := From to Till do begin
    if Terminated then Exit;
    ChangedID := 0;
    CommentPoolMutex.Acquire;
    try
      if I >= FMainPool.Count then Break;
      Item := FMainPool[I];
      if Item.Status in [Created, Pending] then begin
        if TimeNow - Item.Time > MDiscardBefore / MSecsPerDay then
          Item.Status := Removed
        else if Item.Time - TimeNow <= MAcceptAfter / MSecsPerDay then
          DoDispatch(Item)
        else if Item.Status = Created then
          Item.Status := Pending
        else
          Continue;
        ChangedID := Item.ID;
      end;
      if (Item.Status = Removed) and (I = FPoolTail + 1) then FPoolTail := I;
    finally
      CommentPoolMutex.Release;
    end;
    if ChangedID <> 0 then NotifyStatusChanged(ChangedID);
  end;
end;

// Lock order when both pools are needed: comment pool, then live pool.
procedure TDispatchThread.DoDispatch(AComment: TComment);
var
  Live: TLiveComment;
begin
  Live := TLiveComment.Create;
  try
    Live.Body := AComment;
    Live.Content := AComment.Content;
    Live.Effect := AComment.Effect;
    LiveCommentPoolMutex.Acquire;
    try
      FLivePool.Add(Live);
      Live := nil;
      AComment.Status := Starting;
    finally
      LiveCommentPoolMutex.Release;
    end;
  finally
    Live.Free;
  end;
  RenderWake.SetEvent;
end;

procedure TDispatchThread.Execute;
var
  PoolCount: Integer;
  Delay: Cardinal;
begin
  NameThreadForDebugging('Dispatch');
  while not Terminated do begin
    CommentPoolMutex.Acquire;
    try
      PoolCount := FMainPool.Count;
    finally
      CommentPoolMutex.Release;
    end;
    CheckPool(FPoolTail + 1, PoolCount - 1);
    if FPoolTail + 1 < PoolCount then Delay := FCycle else Delay := 1000;
    DispatchEvent.WaitFor(Delay);
  end;
end;

procedure TDispatchThread.NotifyStatusChanged(CommentID: Integer);
begin
  TThread.Queue(Self, procedure
    begin
      if Assigned(frmControl) and frmControl.SysReady then
        frmControl.UpdateListView(CommentID);
    end);
end;

end.
