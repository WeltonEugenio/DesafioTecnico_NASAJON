unit UIBGEEnrichmentStrategy;

interface

uses
  UIEnrichmentStrategy, UIBGEService, UMunicipio, UDTO;

type
  TIBGEEnrichmentStrategy = class(TInterfacedObject, IEnrichmentStrategy)
  private
    FIBGE: TIBGEService;
  public
    constructor Create(pIBGE: TIBGEService);
    function ResolverLinha(const pMunicipio: TMunicipio): TResultadoLinha;
  end;

implementation

constructor TIBGEEnrichmentStrategy.Create(pIBGE: TIBGEService);
begin
  inherited Create;
  FIBGE := pIBGE;
end;

function TIBGEEnrichmentStrategy.ResolverLinha(const pMunicipio: TMunicipio): TResultadoLinha;
begin
  Result := FIBGE.LocalizarMunicipioCorrespondente(pMunicipio.Nome,
    pMunicipio.Populacao, pMunicipio.UF);
end;

end.
