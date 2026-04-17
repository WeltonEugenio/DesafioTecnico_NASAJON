unit UMunicipio;

interface

type

  TMunicipio = class
  private
    FNome: string;
    FPopulacao: Int64;
    FUF: string;
  public
    constructor Create(const pNome: string; pPopulacao: Int64; const pUF: string = '');

    property Nome: string read FNome;
    property Populacao: Int64 read FPopulacao;
    property UF: string read FUF;
  end;

implementation

constructor TMunicipio.Create(const pNome: string; pPopulacao: Int64; const pUF: string);
begin
  inherited Create;
  FNome := pNome;
  FPopulacao := pPopulacao;
  FUF := pUF;
end;

end.
