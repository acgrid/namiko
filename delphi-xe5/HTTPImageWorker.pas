unit HTTPImageWorker;

interface

uses
  System.SysUtils, System.Classes, IdComponent, HTTPWorker, NamikoTypes;

type
  THTTPImageWorker = class(THTTPJobThread)
  private
    FLastProgress: Integer;
    procedure DoList;
    procedure DoDownload;
    procedure DownloadProgress(ID: Int64; Percent: Integer);
  protected
    procedure Progress(Sender: TObject; Mode: TWorkMode; Count: Int64); override;
    procedure ProcessJob; override;
  end;

implementation

uses
  Winapi.Windows, System.JSON, System.DateUtils, Vcl.ComCtrls,
  CtrlForm, ImageMgrForm, JPEGUtils;

procedure THTTPImageWorker.DoList;
var
  Root, Value: TJSONValue;
  Obj: TJSONObject;
  ID, ImageSize, Timestamp: Int64;
  Received, Committed: TTime;
  Author: TCommentAuthor;
  Key, Signature: string;
begin
  Root := RequestJSON(ActionURL('image-list'));
  try
    if not (Root is TJSONArray) then raise EConvertError.Create('image-list 响应应为数组');
    for Value in TJSONArray(Root) do begin
      if Terminated then Exit;
      if not (Value is TJSONObject) then Continue;
      Obj := TJSONObject(Value);
      if not TryJSONInteger(Obj, 'ID', 1, High(Int64), ID) or
         not ReadAuthor(Obj, Author, Received) or
         not ReadImage(Obj, Key, Signature, ImageSize) then Continue;
      Committed := 0;
      if TryJSONInteger(Obj, 'COMMIT', 1, MaxUnixTime, Timestamp) then
        Committed := UnixToDateTime(Timestamp, False);
      Synchronize(procedure
        begin
          if not Terminated and not frmControl.Closing then
            frmImageManager.AddImageComment(ID, Received, Committed, Author, Key, Signature, ImageSize);
        end);
    end;
  finally
    Root.Free;
  end;
end;

procedure THTTPImageWorker.DownloadProgress(ID: Int64; Percent: Integer);
begin
  TThread.Queue(Self, procedure
    var
      Row: TListItem;
    begin
      if Terminated or frmControl.Closing then Exit;
      Row := frmImageManager.FindListItem(ID);
      if Assigned(Row) then begin
        if Percent < 0 then Row.SubItems[TI_FLAG_DL] := '下载失败'
        else Row.SubItems[TI_FLAG_DL] := Format('%d%%', [Percent]);
      end;
    end);
end;

procedure THTTPImageWorker.Progress(Sender: TObject; Mode: TWorkMode; Count: Int64);
var
  Percent: Integer;
  Total: Int64;
begin
  inherited;
  if (Job.Action <> ImageDownload) or (Mode <> wmRead) then Exit;
  Total := Worker.Response.ContentLength;
  if (Total <= 0) or (Count > Total) or (Count > MaxImageBytes) then Exit;
  Percent := 100 * Count div Total;
  if Percent <> FLastProgress then begin
    FLastProgress := Percent;
    DownloadProgress(Job.ID, Percent);
  end;
end;

procedure THTTPImageWorker.DoDownload;
var
  Path, TempPath: string;
  Bytes: TBytes;
  Stream: TFileStream;
  FileSize: Int64;
  Width, Height: Word;
begin
  if not IsValidImageKey(Job.ImageKey) then begin
    ReportLog('拒绝非法图片键名', logWarning);
    Exit;
  end;
  Path := TImageComment.FileNameForKey(Job.ImageKey);
  FLastProgress := -1;
  Bytes := RequestBytes(ActionURL('image-download') + '&image=' + Job.ImageKey, MaxImageBytes);
  if (Length(Bytes) < 4) or (Bytes[High(Bytes) - 1] <> $FF) or (Bytes[High(Bytes)] <> $D9) then
    raise EStreamError.Create('JPEG 文件不完整');

  // Never truncate a previously valid image on an interrupted download.
  TempPath := Path + '.' + TGUID.NewGuid.ToString + '.part';
  Stream := TFileStream.Create(TempPath, fmCreate or fmShareExclusive);
  try
    try
      Stream.WriteBuffer(Bytes[0], Length(Bytes));
    finally
      Stream.Free;
    end;
    if not JPEGDimensions(TempPath, FileSize, Width, Height) or (Width = 0) or (Height = 0)
       or (Int64(Width) * Height > 32 * 1024 * 1024) then
      raise EStreamError.Create('JPEG 尺寸无效');
    if Terminated then Exit;
    if not MoveFileEx(PChar(TempPath), PChar(Path), MOVEFILE_REPLACE_EXISTING) then
      RaiseLastOSError;
  finally
    if FileExists(TempPath) then System.SysUtils.DeleteFile(TempPath);
  end;
  Synchronize(procedure
    begin
      if not Terminated and not frmControl.Closing then frmImageManager.NotifyDownloaded(Job.ID);
    end);
end;

procedure THTTPImageWorker.ProcessJob;
begin
  case Job.Action of
    ImageList:
      try
        DoList;
      finally
        Synchronize(procedure
          begin
            if not Terminated and not frmControl.Closing then
              frmImageManager.ActionLoadListOKExecute(frmImageManager);
          end);
      end;
    ImageDownload:
      try
        DoDownload;
      except
        DownloadProgress(Job.ID, -1);
        raise;
      end;
    ImageCommit, ImageDiscard:
      begin
        if Job.Action = ImageCommit then begin
          if not RequestOK('image-commit') then Exit;
        end
        else if not RequestOK('image-discard') then Exit;
        Synchronize(procedure
          begin
            if Terminated or frmControl.Closing then Exit;
            if Job.Action = ImageCommit then frmImageManager.NotifyCommitted(Job.ID)
            else frmImageManager.NotifyDiscarded(Job.ID);
          end);
      end;
  end;
end;

end.
