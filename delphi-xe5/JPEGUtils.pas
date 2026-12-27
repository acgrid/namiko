{Adopt from http://www.swissdelphicenter.ch/torry/showcode.php?id=1896}
unit JPEGUtils;

interface
uses
  Winapi.Windows, Vcl.Graphics, System.SysUtils, System.Classes, JPEG;

  procedure SmoothResize(Src, Dst: TBitmap);
  function LoadJPEGPictureFile(Bitmap: TBitmap; FilePath: string): Boolean;
  function SaveJPEGPictureFile(Bitmap: TBitmap; FilePath, FileName: string;
  Quality: Integer): Boolean;
  function JPEGDimensions(Filename: string; var FileSize: Int64; var X, Y: Word): Boolean; overload;
  function JPEGDimensions(const Bytes: TBytes; out X, Y: Word): Boolean; overload;
implementation

type
  TRGBArray = array[Word] of TRGBTriple;
  pRGBArray = ^TRGBArray;

{---------------------------------------------------------------------------
-----------------------}

procedure SmoothResize(Src, Dst: TBitmap);
var
  x, y: Integer;
  xP, yP, xP2, yP2: Int64;
  SrcLine1, SrcLine2: pRGBArray;
  t3, NextX: Integer;
  z, z2, iz2: Integer;
  DstLine: pRGBArray;
  w1, w2, w3, w4: Integer;
begin
  if Src.Empty or Dst.Empty then Exit;
  Src.PixelFormat := pf24Bit;
  Dst.PixelFormat := pf24Bit;

  if (Src.Width = Dst.Width) and (Src.Height = Dst.Height) then
    Dst.Assign(Src)
  else
  begin
    xP2 := Int64(Src.Width - 1) * $10000 div Dst.Width;
    yP2 := Int64(Src.Height - 1) * $10000 div Dst.Height;
    yP  := 0;

    for y := 0 to pred(Dst.Height) do
    begin
      DstLine := Dst.ScanLine[y];
      xP := 0;

      SrcLine1 := Src.ScanLine[yP shr 16];

      if (yP shr 16 < pred(Src.Height)) then
        SrcLine2 := Src.ScanLine[succ(yP shr 16)]
      else
        SrcLine2 := Src.ScanLine[yP shr 16];

      z2  := succ(yP and $FFFF);
      iz2 := succ((not yp) and $FFFF);
      for x := 0 to pred(Dst.Width) do
      begin
        t3 := xP shr 16;
        NextX := t3;
        if NextX < Src.Width - 1 then Inc(NextX);
        z  := xP and $FFFF;
        w2 := MulDiv(z, iz2, $10000);
        w1 := iz2 - w2;
        w4 := MulDiv(z, z2, $10000);
        w3 := z2 - w4;
        DstLine[x].rgbtRed := (SrcLine1[t3].rgbtRed * w1 +
          SrcLine1[NextX].rgbtRed * w2 +
          SrcLine2[t3].rgbtRed * w3 + SrcLine2[NextX].rgbtRed * w4) shr 16;
        DstLine[x].rgbtGreen :=
          (SrcLine1[t3].rgbtGreen * w1 + SrcLine1[NextX].rgbtGreen * w2 +

          SrcLine2[t3].rgbtGreen * w3 + SrcLine2[NextX].rgbtGreen * w4) shr 16;
        DstLine[x].rgbtBlue := (SrcLine1[t3].rgbtBlue * w1 +
          SrcLine1[NextX].rgbtBlue * w2 +
          SrcLine2[t3].rgbtBlue * w3 +
          SrcLine2[NextX].rgbtBlue * w4) shr 16;
        Inc(xP, xP2);
      end; {for}
      Inc(yP, yP2);
    end; {for}
  end; {if}
end; {SmoothResize}

{---------------------------------------------------------------------------
-----------------------}

function LoadJPEGPictureFile(Bitmap: TBitmap; FilePath: string): Boolean;
var
  JPEGImage: TJPEGImage;
begin
  if (FilePath = '') then    // No FileName so nothing
    Result := False  //to load - return False...
  else
  begin
    try  // Start of try except
      JPEGImage := TJPEGImage.Create;  // Create the JPEG image... try  // now
      try  // to load the file but
        JPEGImage.LoadFromFile(FilePath);
        // might fail...with an Exception.
        Bitmap.Assign(JPEGImage);
        Result := True;
        // Assign the image to our bitmap.
        // Got it so return True.
      finally
        JPEGImage.Free;  // ...must get rid of the JPEG image. finally
      end; {try}
    except
      Result := False; // Oops...never Loaded, so return False.
    end; {try}
  end; {if}
end; {LoadJPEGPictureFile}


{---------------------------------------------------------------------------
-----------------------}


function SaveJPEGPictureFile(Bitmap: TBitmap; FilePath, FileName: string;
  Quality: Integer): Boolean;
begin
  Result := ForceDirectories(FilePath);
  if not Result then Exit;
  with TJPEGImage.Create do
  try
    Assign(Bitmap);
    CompressionQuality := Quality;
    SaveToFile(FilePath + FileName);
  finally
    Free;
  end;
end; {SaveJPEGPictureFile}

// Skip whole marker segments, including APP data containing EXIF thumbnails.
// On success the stream is positioned just after the first scan header.
function ReadJPEGHeader(Stream: TStream; out X, Y: Word): Boolean;
var
  Marker: Byte;
  Signature, SegmentLength: Word;
  Next, Total: Int64;
begin
  Result := False;
  X := 0;
  Y := 0;
  Total := Stream.Size;
  if (Stream.Read(Signature, 2) <> 2) or (Signature <> $D8FF) then Exit;
  while Stream.Position < Total do begin
    if (Stream.Read(Marker, 1) <> 1) or (Marker <> $FF) then Exit;
    repeat
      if Stream.Read(Marker, 1) <> 1 then Exit;
    until Marker <> $FF;
    if Marker in [$00, $D0..$D9] then Exit;
    if Marker = $01 then Continue;
    if Stream.Read(SegmentLength, 2) <> 2 then Exit;
    SegmentLength := Swap(SegmentLength);
    if SegmentLength < 2 then Exit;
    Next := Stream.Position + SegmentLength - 2;
    if Next > Total then Exit;
    if Marker in [$C0..$C2] then begin
      if SegmentLength < 8 then Exit;
      Stream.Seek(1, soCurrent); // sample precision
      if (Stream.Read(Y, 2) <> 2) or (Stream.Read(X, 2) <> 2) then Exit;
      X := Swap(X);
      Y := Swap(Y);
    end;
    Stream.Position := Next;
    if Marker = $DA then
      Exit((SegmentLength >= 8) and (X > 0) and (Y > 0) and (Next < Total));
  end;
end;

function JPEGDimensions(Filename: string; var FileSize: Int64; var X, Y: Word): Boolean;
var
  Stream: TFileStream;
begin
  Stream := TFileStream.Create(Filename, fmOpenRead or fmShareDenyNone);
  try
    FileSize := Stream.Size;
    Result := ReadJPEGHeader(Stream, X, Y);
  finally
    Stream.Free;
  end;
end;

function JPEGDimensions(const Bytes: TBytes; out X, Y: Word): Boolean;
var
  Stream: TBytesStream;
  I: NativeInt;
begin
  Stream := TBytesStream.Create(Bytes);
  try
    if not ReadJPEGHeader(Stream, X, Y) then Exit(False);
    // A camera may append padding, metadata or another image after EOI.
    for I := Stream.Position to High(Bytes) - 1 do
      if (Bytes[I] = $FF) and (Bytes[I + 1] = $D9) then Exit(True);
    Result := False;
  finally
    Stream.Free;
  end;
end;

end.
