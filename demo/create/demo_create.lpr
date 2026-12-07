program demo_create;

{$mode objfpc}{$H+}
{$APPTYPE CONSOLE}

{ Creates a small PDF from scratch with pdfium4laz: text, a vector rectangle and a
  bitmap image on page 1, a short note on page 2.

  Usage: demo_create [font.ttf] [output.pdf]

  Without arguments it looks for a common TrueType font (Arial on Windows/macOS,
  DejaVu Sans on Linux) and writes output_pdfium4laz.pdf in the current folder.
  The PDFium library is searched next to the executable, as for the other demos. }

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  Classes, SysUtils, Graphics, PdfiumLib, PdfiumCore, PdfiumCreate;

const
  DEFAULT_OUTPUT = 'output_pdfium4laz.pdf';

function FindDefaultFont: String;
const
  CANDIDATES: array[0..5] of String = (
    'C:\Windows\Fonts\arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/TTF/DejaVuSans.ttf',
    '/Library/Fonts/Arial.ttf',
    '/System/Library/Fonts/Supplemental/Arial.ttf');
var
  i: Integer;
begin
  Result := '';
  for i := Low(CANDIDATES) to High(CANDIDATES) do
    if FileExists(CANDIDATES[i]) then
    begin
      Result := CANDIDATES[i];
      exit;
    end;
end;

procedure CreateReport(const AFontFile, AOutputFile: String);
const
  IMG_SIZE = 100;
var
  Creator: TPdfCreator;
  Page: TPdfPage;
  Font: TPdfFont;
  Pixels: array of LongWord;
  x, y: Integer;
begin
  Creator := TPdfCreator.Create;
  try
    Font := Creator.LoadFont(AFontFile);

    { ---- Page 1 (A4). The origin is the BOTTOM-left corner: Y = 780 is near the top. ---- }
    Page := Creator.AddPage(PDF_PAGE_A4_WIDTH, PDF_PAGE_A4_HEIGHT);

    { 1. Text (UTF-8 source, embedded TrueType font) }
    Creator.DrawText(Page, Font, 'Report generated with pdfium4laz - Page 1 A4', 50, 780, 20, RGBToColor(20, 50, 120));
    Creator.DrawText(Page, Font, 'Accents and symbols: àèìòù – € – ©', 50, 755, 12, clBlack);

    { 2. Vector graphics: filled rectangle with an outline }
    Creator.DrawRect(Page, 50, 650, 200, 40, RGBToColor(70, 130, 180), clBlack, 1.5);

    { 3. Bitmap image: 100x100 BGRA pixels built in memory ($AARRGGBB per LongWord) }
    SetLength(Pixels, IMG_SIZE * IMG_SIZE);
    for y := 0 to IMG_SIZE - 1 do
      for x := 0 to IMG_SIZE - 1 do
        Pixels[y * IMG_SIZE + x] := $FF000000 or (LongWord(x * 255 div (IMG_SIZE - 1)) shl 16) or
          (LongWord(y * 255 div (IMG_SIZE - 1)) shl 8) or $22;
    { Scaled to 100x100 points, bottom-left corner at (50, 500) }
    Creator.DrawImageBGRA(Page, Pixels[0], IMG_SIZE, IMG_SIZE, 50, 500, 100, 100);

    { ---- Page 2 (US Letter) ---- }
    Page := Creator.AddPage(PDF_PAGE_LETTER_WIDTH, PDF_PAGE_LETTER_HEIGHT);
    Creator.DrawText(Page, Font, 'Page 2 US Letter', 50, 740, 16, clBlack);

    Creator.SaveToFile(AOutputFile);
  finally
    Creator.Free;
  end;
end;

var
  FontFile, OutputFile: String;
begin
  try
    if ParamCount >= 1 then
      FontFile := ParamStr(1)
    else
      FontFile := FindDefaultFont;
    if (FontFile = '') or not FileExists(FontFile) then
      raise Exception.Create('TrueType font not found. Using: demo_create <font.ttf> [output.pdf]');
    if ParamCount >= 2 then
      OutputFile := ParamStr(2)
    else
      OutputFile := DEFAULT_OUTPUT;
    CreateReport(FontFile, OutputFile);
    WriteLn('PDF created: ', OutputFile);
  except
    on E: Exception do
    begin
      WriteLn('ERROR: ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
