unit TCPClientWorker;

interface

uses
  System.Classes, NamikoTypes, LogForm, IdTCPClient, IdGlobal;

type
  TCPClientThread = class(TThread)
  constructor Create(ConnectionString: string);
  protected
    FHost, FActivity: string;
    FPort: Word;
    procedure Execute; override;
    procedure ReportLog(Info: string; Level: TLogType = logInfo);
  end;

implementation

uses
  System.SysUtils;

constructor TCPClientThread.Create(ConnectionString: string);
var
  Colon, Slash, PortNumber: Integer;
  PortText: string;
  C: Char;
begin
  inherited Create(False);
  ConnectionString := Trim(ConnectionString);
  Colon := Pos(':', ConnectionString);
  Slash := Pos('/', ConnectionString);
  if (Colon <= 1) or (Slash <= Colon + 1) or (Slash >= Length(ConnectionString)) then Exit;
  FHost := Trim(Copy(ConnectionString, 1, Colon - 1));
  FActivity := Trim(Copy(ConnectionString, Slash + 1, MaxInt));
  PortText := Copy(ConnectionString, Colon + 1, Slash - Colon - 1);
  for C in PortText do
    if not CharInSet(C, ['0'..'9']) then Exit;
  if (FHost = '') or (FActivity = '') or (Pos(#13, FActivity) > 0) or
     (Pos(#10, FActivity) > 0) or not TryStrToInt(PortText, PortNumber) or
     (PortNumber < 1) or (PortNumber > 65535) then Exit;
  FPort := PortNumber;
end;

procedure TCPClientThread.Execute;
var
  Client: TIdTCPClient;
  Line: string;
begin
  NameThreadForDebugging('TCPClient');
  if Terminated then Exit;
  if FPort = 0 then begin
    ReportLog('TCP 地址格式应为 主机:端口/活动ID', logWarning);
    Exit;
  end;
  try
    Client := TIdTCPClient.Create(nil);
    try
      Client.Host := FHost;
      Client.Port := FPort;
      Client.ConnectTimeout := 3000;
      Client.ReadTimeout := 500;
      Client.Connect;
      if Terminated then Exit;
      Client.IOHandler.Write(FActivity);
      while not Terminated and Client.Connected do begin
        Line := Client.IOHandler.ReadLn(LF, 500, 65536);
        if not Client.IOHandler.ReadLnTimedOut then ReportLog(Line);
      end;
    finally
      FreeAndNil(Client);
    end;
  except
    on E: Exception do
      if not Terminated then ReportLog(E.Message, logWarning);
  end;
end;

procedure TCPClientThread.ReportLog(Info: string; Level: TLogType = logInfo);
begin
  if Assigned(frmLog) then frmLog.LogAdd(Info, 'TCP', Level);
end;

end.
