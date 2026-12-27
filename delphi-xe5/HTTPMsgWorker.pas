unit HTTPMsgWorker;

interface

uses
  HTTPWorker;

type
  THTTPMsgWorker = class(THTTPJobThread)
  private
    procedure DoList;
  protected
    procedure ProcessJob; override;
  end;

implementation

uses
  System.Classes, System.SysUtils, System.JSON, NamikoTypes, CtrlForm, MsgViewForm;

procedure THTTPMsgWorker.DoList;
var
  Root, Value: TJSONValue;
  Obj: TJSONObject;
  ID: Int64;
  Received: TTime;
  Author: TCommentAuthor;
  Kind, Content: string;
begin
  Root := RequestJSON(ActionURL('srv-msg-list'));
  try
    if not (Root is TJSONArray) then raise EConvertError.Create('srv-msg-list 响应应为数组');
    for Value in TJSONArray(Root) do begin
      if Terminated then Exit;
      if not (Value is TJSONObject) then Continue;
      Obj := TJSONObject(Value);
      if not TryJSONInteger(Obj, 'ID', 1, High(Int64), ID) or
         not ReadAuthor(Obj, Author, Received) or
         not ReadMessage(Obj, Kind, Content) then Continue;
      Synchronize(procedure
        begin
          if not Terminated and not frmControl.Closing then
            frmMessages.AddSrvMessage(ID, Received, Author, Kind, Content);
        end);
    end;
  finally
    Root.Free;
  end;
end;

procedure THTTPMsgWorker.ProcessJob;
begin
  case Job.Action of
    MessageList:
      try
        DoList;
      finally
        Synchronize(procedure
          begin
            if not Terminated and not frmControl.Closing then frmMessages.NotifyListCompleted;
          end);
      end;
    MessageDone:
      if RequestOK('srv-msg-markdone') then
        Synchronize(procedure
          begin
            if not Terminated and not frmControl.Closing then frmMessages.NotifyMarkedDone(Job.ID);
          end);
  end;
end;

end.
