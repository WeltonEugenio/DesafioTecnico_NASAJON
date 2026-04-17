program DesafioTecnicoNasajon;

{$APPTYPE CONSOLE}

{$R *.res}

uses
  System.SysUtils,
  UDTO in 'models\UDTO.pas',
  UMunicipio in 'models\UMunicipio.pas',
  UCSVRepository in 'repositories\UCSVRepository.pas',
  UIBGEService in 'services\UIBGEService.pas',
  UStatsService in 'services\UStatsService.pas',
  UAPIClient in 'services\UAPIClient.pas',
  UIEnrichmentStrategy in 'strategies\UIEnrichmentStrategy.pas',
  UIBGEEnrichmentStrategy in 'strategies\UIBGEEnrichmentStrategy.pas',
  UMain in 'main\UMain.pas';

var
  vSaiComErro: Boolean;

begin
  vSaiComErro := False;
  try
    try
      Run;
    except
      on E: Exception do
      begin
        Writeln(E.ClassName, ': ', E.Message);
        vSaiComErro := True;
      end;
    end;
  finally
    Writeln;
    Write('Pressione Enter para fechar... ');
    ReadLn;
    if vSaiComErro then
      Halt(2);
  end;
end.
