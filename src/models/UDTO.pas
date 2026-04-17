unit UDTO;

interface

type
  TResultadoLinha = record
    MunicipioInput: string;
    PopulacaoInput: Int64;
    MunicipioIBGE: string;
    UF: string;
    Regiao: string;
    IdIBGE: Int64;
    Status: string;

    class function Nova(const pMunicipioInput: string; pPopulacao: Int64): TResultadoLinha; static;
  end;

const
  STATUS_OK = 'OK';
  STATUS_NAO_ENCONTRADO = 'NAO_ENCONTRADO';
  STATUS_ERRO_API = 'ERRO_API';
  STATUS_AMBIGUO = 'AMBIGUO';

implementation


class function TResultadoLinha.Nova(const pMunicipioInput: string; pPopulacao: Int64): TResultadoLinha;
begin
  Result.MunicipioInput := pMunicipioInput;
  Result.PopulacaoInput := pPopulacao;
  Result.MunicipioIBGE := '';
  Result.UF := '';
  Result.Regiao := '';
  Result.IdIBGE := 0;
  Result.Status := STATUS_NAO_ENCONTRADO;
end;

end.
