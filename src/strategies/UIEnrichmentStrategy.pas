unit UIEnrichmentStrategy;

interface

uses
  UMunicipio, UDTO;

type
  IEnrichmentStrategy = interface
  ['{77EC8F73-86EE-4225-B3E4-B7D6AC152F59}']
    function ResolverLinha(const pMunicipio: TMunicipio): TResultadoLinha;
  end;

implementation

end.
