{Adopt from http://www.swissdelphicenter.ch/torry/showcode.php?id=1896}
unit JPEGUtils;

interface
uses
  Winapi.Windows, Vcl.Graphics, System.SysUtils, System.Classes, JPEG;

  procedure SmoothResize(Src, Dst: TBitmap);
  function LoadJPEGPictureFile(Bitmap: TBitmap; FilePath: string): Boolean;
  function SaveJPEGPictureFile(Bitmap: TBitmap; FilePath, FileName: string;
  Quality: Integer): Boolean;
  function JPEGDimensions(Filename : string; var FileSize: Int64; var X, Y : Word): Boolean;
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

function JPEGDimensions(Filename : string; var FileSize: Int64; var X, Y : Word): Boolean;
var
  SegmentPos : Integer;
  SOIcount : Integer;
  b : byte;
begin
  Result  := False;
  with TFileStream.Create(Filename, fmOpenRead or fmShareDenyNone) do
  begin
    try
      FileSize := Size;
      X := 0;
      Y := 0;
      if Size < 10 then Exit;
      Position := 0;
      Read(X, 2);
      if (X <> $D8FF) then
        Exit;
      SOIcount  := 0;
      Position  := 0;
      while (Position + 7 < Size) do
      begin
        Read(b, 1);
        if (b = $FF) then begin
          Read(b, 1);
          if (b = $D8) then
            inc(SOIcount);
          if (b = $DA) then
            break;
        end; {if}
      end; {while}
      if (b <> $DA) then
        exit;
      SegmentPos  := -1;
      Position    := 0;
      while (Position + 7 < Size) do
      begin
        Read(b, 1);
        if (b = $FF) then
        begin
          Read(b, 1);
          if (b in [$C0, $C1, $C2]) then
          begin
            SegmentPos  := Position;
            dec(SOIcount);
            if (SOIcount = 0) then
              break;
          end; {if}
        end; {if}
      end; {while}
      if (SegmentPos = -1) then
        exit;
      if (Position + 7 > Size) then
        exit;
      Position := SegmentPos + 3;
      Read(Y, 2);
      Read(X, 2);
      X := Swap(X);
      Y := Swap(Y);
      Result  := true;
    finally
      Free;
    end; {try}
  end; {with}
end; {JPEGDimensions}

end.
