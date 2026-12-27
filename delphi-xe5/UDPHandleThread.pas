unit UDPHandleThread;

interface

uses
  System.SysUtils, System.DateUtils, System.UIConsts,
  IdUDPServer, IdGlobal, IdSocketHandle, System.JSON, NamikoTypes, LogForm;

type
  TUDPHandleThread = class(TIdUDPListenerThread)
  protected
    FNetPassword: string;
    procedure Run; override; // REMIND: UDPRead & UDPException is not marked override-able so you have to override the upper procedure
  public
    procedure UDPRead;
    procedure UDPException;
    procedure UDPResponse(AResponse: TJSONObject);
    procedure ReportLog(Info: string; Level: TLogType = logInfo);
    constructor Create(AOwner: TIdUDPServer; ABinding: TIdSocketHandle); override;
end;

implementation

uses
  System.Classes, CtrlForm, HTTPWorker;

{ TUDPHandleThread }

function ParseFormatData(const JFormat: TJSONObject): TCommentFormat;
var
  Field: string;
  Size: Double;
begin
  Result := Default(TCommentFormat);
  Result.DefaultName := True;
  Result.DefaultSize := True;
  Result.DefaultColor := True;
  Result.DefaultStyle := True;
  Field := JSONText(JFormat, 'N');
  if (Field <> '') and (Field <> 'DEF_FN') and (Length(Field) <= 128) then begin
    Result.DefaultName := False;
    Result.FontName := Field;
  end;
  if TryStrToFloat(JSONText(JFormat, 'S'), Size, TFormatSettings.Invariant) and
     (Size >= 1) and (Size <= 256) then begin
    Result.DefaultSize := False;
    Result.FontSize := Size;
  end;
  Field := JSONText(JFormat, 'C');
  if (Field <> '') and (Field <> 'DEF_FC') and (Length(Field) <= 32) then begin
    Result.FontColor := StringToAlphaColor(Field);
    Result.DefaultColor := False;
  end;
  Field := JSONText(JFormat, 'D');
  if (Field <> '') and (Field <> 'DEF_FP') then begin
    Result.DefaultStyle := False;
    Result.FontStyle := 0;
  end;
end;

constructor TUDPHandleThread.Create(AOwner: TIdUDPServer; ABinding: TIdSocketHandle);
begin
  inherited Create(AOwner, ABinding);
  SharedConfigurationMutex.Acquire;
  try
    FNetPassword := frmControl.NetPassword;
  finally
    SharedConfigurationMutex.Release;
  end;
end;

procedure TUDPHandleThread.Run;
var
  PeerIP: string;
  PeerPort : TIdPort;
  PeerIPVersion: TIdIPVersion;
  ByteCount: Integer;
begin
  if FBinding.Select(AcceptWait) then try
    // Doublecheck to see if we've been stopped
    // Depending on timing - may not reach here if it is in ancestor run when thread is stopped
    if not Stopped then begin
      SetLength(FBuffer, FServer.BufferSize);
      ByteCount := FBinding.RecvFrom(FBuffer, PeerIP, PeerPort, PeerIPVersion);
      FBinding.SetPeer(PeerIP, PeerPort, PeerIPVersion);
      if ByteCount > 0 then
      begin
        SetLength(FBuffer, ByteCount);
        if FServer.ThreadedEvent then begin
          UDPRead;
        end else begin
          Synchronize(UDPRead);
        end;
      end;
    end;
  except
    // exceptions should be ignored so that other clients can be served in case of a DOS attack
    on E : Exception do
    begin
      FCurrentException := E.Message;
      FCurrentExceptionClass := E.ClassType;
      if FServer.ThreadedEvent then begin
        UDPException;
      end else begin
        Synchronize(UDPException);
      end;
    end;
  end;
end;

procedure TUDPHandleThread.UDPRead;
var
  Root: TJSONValue;
  Obj, Response: TJSONObject;
  Request, Content: string;
  Count: Integer;
  Timestamp: Int64;
  LTime, RTime: TDateTime;
  Author: TCommentAuthor;
  Style: TCommentFormat;

  procedure Reject(const Status, Field, Detail: string);
  begin
    Response.AddPair('Result', Status);
    Response.AddPair(Field, Detail);
    UDPResponse(Response);
  end;

begin
  Response := TJSONObject.Create;
  try
    try
      Root := ParseUTF8JSON(BytesOf(FBuffer, Length(FBuffer)));
    except
      on E: EConvertError do begin
        Reject('Bad Request', 'Debug', 'Invalid JSON');
        Exit;
      end;
    end;
    try
      if not (Root is TJSONObject) then begin
        Reject('Bad Request', 'Debug', 'Missing Request Field');
        Exit;
      end;
      Obj := TJSONObject(Root);
      Request := JSONText(Obj, 'Request');
      LTime := Now;
      if Request = 'Query' then begin
        CommentPoolMutex.Acquire;
        try
          Count := frmControl.CommentPool.Count;
        finally
          CommentPoolMutex.Release;
        end;
        Response.AddPair('Result', 'QueryOK');
        Response.AddPair('CommentCount', IntToStr(Count));
        Response.AddPair('LocalTime', TimeToStr(LTime));
        UDPResponse(Response);
        Exit;
      end;
      if Request <> 'Data' then begin
        if Request = '' then Reject('Bad Request', 'Debug', 'Missing Request Field')
        else Reject('Bad Request', 'Debug', 'Unknown Request Type: ' + Request);
        Exit;
      end;
      if not (Obj.GetValue('Auth') is TJSONString) then begin
        Reject('Bad Request', 'Debug', 'Missing Auth Field');
        Exit;
      end;
      if JSONText(Obj, 'Auth') <> FNetPassword then begin
        Reject('Rejected', 'Reason', 'Key dismatch');
        Exit;
      end;
      if not (Obj.GetValue('DM') is TJSONString) then begin
        Reject('Bad Request', 'Debug', 'Missing Content Field');
        Exit;
      end;
      Content := JSONText(Obj, 'DM');
      if Content = '' then begin
        Reject('Rejected', 'Reason', 'Empty Content');
        Exit;
      end;
      if Length(Content) > 1000 then begin
        Reject('Rejected', 'Reason', 'Large Content');
        Exit;
      end;
      Author := Default(TCommentAuthor);
      Author.Source := Internet;
      Author.Address := JSONText(Obj, 'IP');
      if Author.Address = '' then begin
        Reject('Bad Request', 'Debug', 'Missing Source Field');
        Exit;
      end;
      if not TryJSONInteger(Obj, 'TS', 0, MaxUnixTime, Timestamp) then begin
        Reject('Bad Request', 'Debug', 'Missing Time Field');
        Exit;
      end;
      RTime := UnixToDateTime(Timestamp);
      try
        Style := ParseFormatData(Obj);
      except
        on E: EConvertError do begin
          Reject('Bad Request', 'Debug', 'Invalid Format');
          Exit;
        end;
      end;
      // The misspelling is part of the existing wire protocol.
      Response.AddPair('Result', 'Recvived');
      Response.AddPair('Length', IntToStr(Length(Content)));
      UDPResponse(Response);
      TThread.Queue(Self, procedure
        var
          Effect: TCommentEffect;
        begin
          if not Assigned(frmControl) or frmControl.Closing then Exit;
          Effect := Default(TCommentEffect);
          Effect.Display := Scroll;
          Effect.StayTime := frmControl.NetDefaultDuration;
          Effect.RepeatCount := 1;
          frmControl.AppendNetComment(0, LTime, RTime, Author, Content, Style, Effect);
        end);
    finally
      Root.Free;
    end;
  finally
    Response.Free;
  end;
end;

procedure TUDPHandleThread.UDPException;
begin
  ReportLog(Format('UDP 异常: %s',[FCurrentException]), logException);
end;

procedure TUDPHandleThread.ReportLog(Info: string; Level: TLogType = logInfo);
begin
  frmLog.LogAdd(Info, 'UDP', Level);
end;

procedure TUDPHandleThread.UDPResponse(AResponse: TJSONObject);
begin
  if Assigned(AResponse) then FBinding.SendTo(FBinding.PeerIP,FBinding.PeerPort,
    AResponse.ToString(),FBinding.IPVersion,IndyTextEncoding_UTF8());
end;

end.
