unit UAPIClient;


interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections;

const
  DEFAULT_CORRECAO_URL =
    'https://mynxlubykylncinttggu.functions.supabase.co/ibge-submit';
  EDGE_TIMEOUT_MS = 30000;

type
  TAPIClient = class
  private
    FBaseUrl: string;
    FToken: string;

  public
    constructor Create(const pBaseUrl, pToken: string);
    function EnviarEstatisticasParaAPI(const pStatsJsonObjectLiteral: string): TPair<Integer, string>;
  end;

implementation

uses
  System.Net.HttpClient, System.Net.URLClient;


constructor TAPIClient.Create(const pBaseUrl, pToken: string);
begin
  inherited Create;
  FBaseUrl := pBaseUrl;
  FToken := pToken;
end;


function TAPIClient.EnviarEstatisticasParaAPI(const pStatsJsonObjectLiteral: string): TPair<Integer, string>;
var
  vClienteHTTP: THTTPClient;
  vCorpoRequisicao: string;
  vRespostaServidor: IHTTPResponse;
  vFluxoDadosCorpo: TStringStream;
  vCabecalhosNet: TNetHeaders;
begin
  Result.Key := 0;
  Result.Value := '';

  vCorpoRequisicao := '{"stats":' + pStatsJsonObjectLiteral + '}';

  vClienteHTTP := THTTPClient.Create;
  vFluxoDadosCorpo := TStringStream.Create(vCorpoRequisicao, TEncoding.UTF8);
  try
    vClienteHTTP.ConnectionTimeout := EDGE_TIMEOUT_MS;
    vClienteHTTP.ResponseTimeout   := EDGE_TIMEOUT_MS;

    SetLength(vCabecalhosNet, 2);
    vCabecalhosNet[0].Name  := 'Authorization';
    vCabecalhosNet[0].Value := 'Bearer ' + FToken;
    vCabecalhosNet[1].Name  := 'Content-Type';
    vCabecalhosNet[1].Value := 'application/json';

    try
      vRespostaServidor := vClienteHTTP.Post(FBaseUrl, vFluxoDadosCorpo, nil, vCabecalhosNet);
      Result.Key := vRespostaServidor.StatusCode;
      Result.Value := vRespostaServidor.ContentAsString;

    except
      on E: Exception do
      begin
        Result.Key := 0;
        Result.Value := 'ERRO_REDE: ' + E.ClassName + ': ' + E.Message;
      end;
    end;

  finally
    FreeAndNil(vClienteHTTP);
    FreeAndNil(vFluxoDadosCorpo);
  end;
end;


end.
