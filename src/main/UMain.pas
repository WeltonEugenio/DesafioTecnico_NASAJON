unit UMain;

interface

procedure Run;

implementation

uses
  System.SysUtils, System.IOUtils, System.JSON, System.Classes,
  System.Generics.Collections,
  Winapi.Windows, Winapi.Wincodec,
  UMunicipio, UDTO, UCSVRepository, UIBGEService, UStatsService, UAPIClient,
  UIEnrichmentStrategy, UIBGEEnrichmentStrategy;

const
  { O uso do ACCESS_TOKEN fixado no código-fonte foi adotado apenas para fins de teste técnico.
    Em ambiente real, o ideal é armazená-lo em uma variável de ambiente.
    A aplicação deve verificar se essa variável está definida e, caso não esteja,
    utilizar o valor presente no código-fonte.
    Por questões de segurança, recomenda-se sempre priorizar o uso da variável de ambiente. }
  ACCESS_TOKEN_IN_CODE = 'eyJhbGciOiJIUzI1NiIsImtpZCI6ImR0TG03UVh1SkZPVDJwZEciLCJ0eXAiOiJKV1QifQ.eyJpc3MiOiJodHRwczovL215bnhsdWJ5a3lsbmNpbnR0Z2d1LnN1cGFiYXNlLmNvL2F1dGgvdjEiLCJzdWIiOiIzMDVjMGY1OC1lNzZkLTQ5NjMtYWE1Ni04MDk5ODY0NTJjOTAiLCJhdWQiOiJhdXRoZW50aWNhdGVkIiwiZXhwIjoxNzc2Mzg1MTMxLCJpYXQiOjE3NzYzODE1MzEsImVtYWlsIjoid2VsdG9uZXVnZW5pb0BnbWFpbC5jb20iLCJwaG9uZSI6IiIsImFwcF9tZXRhZGF0YSI6eyJwcm92aWRlciI6ImVtYWlsIiwicHJvdmlkZXJzIjpbImVtYWlsIl19LCJ1c2VyX21ldGFkYXRhIjp7ImVtYWlsIjoid2VsdG9uZXVnZW5pb0BnbWFpbC5jb20iLCJlbWFpbF92ZXJpZmllZCI6dHJ1ZSwicGhvbmVfdmVyaWZpZWQiOmZhbHNlLCJzdWIiOiIzMDVjMGY1OC1lNzZkLTQ5NjMtYWE1Ni04MDk5ODY0NTJjOTAifSwicm9sZSI6ImF1dGhlbnRpY2F0ZWQiLCJhYWwiOiJhYWwxIiwiYW1yIjpbeyJtZXRob2QiOiJwYXNzd29yZCIsInRpbWVzdGFtcCI6MTc3NjM4MTUzMX1dLCJzZXNzaW9uX2lkIjoiMDAxZjc3ZmYtODk5Ny00Zjc1LTg0NWUtMTdlYzgwY2IzNmU1IiwiaXNfYW5vbnltb3VzIjpmYWxzZX0.IC42X30NN_esP9Z6bXjhkm9vIWnno5uWmK4kY09IKuA';

function ObterVariavelAmbiente(const pNomeVariavel: string): string;
var
  vTamanhoBuffer: Integer;
begin
  vTamanhoBuffer := GetEnvironmentVariable(PChar(pNomeVariavel), nil, 0);

  if vTamanhoBuffer <= 0 then
    Exit('');

  SetLength(Result, vTamanhoBuffer - 1);
  GetEnvironmentVariable(PChar(pNomeVariavel), PChar(Result), vTamanhoBuffer);
end;

function ValidarTokenAcesso(const pTokenParaValidar: string): Boolean;
begin
  Result := Trim(pTokenParaValidar) <> '';
end;


function ResolverUrlCorrecao: string;
begin
  Result := Trim(ObterVariavelAmbiente('PROJECT_FUNCTION_URL'));

  if Result = '' then
    Result := DEFAULT_CORRECAO_URL;
end;

function ObterTokenAcesso: string;
begin
  Result := Trim(ObterVariavelAmbiente('ACCESS_TOKEN'));

  if Result = '' then
    Result := Trim(ACCESS_TOKEN_IN_CODE);
end;

function LocalizarPastaDados: string;
const
  CaminhosRelativos: array[0..3] of string = (
    '..\..\data',
    'data',
    '..\data',
    '..\..\..\data'
  );
var
  vDiretorioDoExecutavel, vCaminhoTentativa: string;
  vIndice: Integer;
begin
  vDiretorioDoExecutavel := ExtractFilePath(ParamStr(0));

  for vIndice := Low(CaminhosRelativos) to High(CaminhosRelativos) do
  begin
    vCaminhoTentativa := TPath.GetFullPath(TPath.Combine(vDiretorioDoExecutavel, CaminhosRelativos[vIndice]));

    if TDirectory.Exists(vCaminhoTentativa) then
      Exit(vCaminhoTentativa);
  end;

  vCaminhoTentativa := TPath.Combine(GetCurrentDir, 'data');

  if TDirectory.Exists(vCaminhoTentativa) then
    Exit(vCaminhoTentativa);

  Result := vCaminhoTentativa;
end;

procedure ImprimirEstatisticasCalculadas(const pStatsJson: string);
begin
  Writeln('Estatisticas calculadas (JSON enviado): ', pStatsJson);
end;

procedure ExibirRespostaDaAPI(const pCorpoResposta: string);
var
  vJsonRaiz: TJSONValue;
  vObjetoResposta: TJSONObject;
  vValorScore, vValorFeedback: TJSONValue;
  vNumeroScore: TJSONNumber;
begin
  vJsonRaiz := TJSONObject.ParseJSONValue(pCorpoResposta);

  if vJsonRaiz = nil then
  begin
    Writeln('Resposta (texto): ', pCorpoResposta);
    Exit;
  end;

  if not (vJsonRaiz is TJSONObject) then
  begin
    Writeln('Resposta (texto): ', pCorpoResposta);
    vJsonRaiz.Free;
    Exit;
  end;

  try
    vObjetoResposta := vJsonRaiz as TJSONObject;
    vValorScore := vObjetoResposta.Values['score'];

    if vValorScore is TJSONNumber then
    begin
      vNumeroScore := vValorScore as TJSONNumber;
      Writeln('Nota (score): ', FormatFloat('0.##', vNumeroScore.AsDouble));
    end
    else if (vValorScore <> nil) and (vValorScore.Value <> '') then
    begin
      Writeln('Nota (score): ', vValorScore.Value);
    end;

    vValorFeedback := vObjetoResposta.Values['feedback'];

    if (vValorFeedback <> nil) and (vValorFeedback.Value <> '') then
    begin
      Writeln('Feedback: ', vValorFeedback.Value);
    end;

  finally
    FreeAndNil(vJsonRaiz);
  end;
end;

function TentarCriarServicoIbgeCarregado: TIBGEService;
begin
  Result := TIBGEService.Create;
  try
    Result.CarregarMunicipios;
  except
    FreeAndNil(Result);
  end;
end;

procedure EnriquecerMunicipios(const pLista: TObjectList<TMunicipio>;
  const pServicoIBGE: TIBGEService; var pLinhas: TArray<TResultadoLinha>);
var
  vEstrategia: IEnrichmentStrategy;
  vIndice: Integer;
begin
  SetLength(pLinhas, pLista.Count);

  if pServicoIBGE <> nil then
  begin
    vEstrategia := TIBGEEnrichmentStrategy.Create(pServicoIBGE);
    for vIndice := 0 to pLista.Count - 1 do
      pLinhas[vIndice] := vEstrategia.ResolverLinha(pLista[vIndice]);
  end
  else
  begin
    Writeln('IBGE indisponivel ou resposta invalida.');

    for vIndice := 0 to pLista.Count - 1 do
    begin
      pLinhas[vIndice] := TResultadoLinha.Nova(pLista[vIndice].Nome, pLista[vIndice].Populacao);
      pLinhas[vIndice].Status := STATUS_ERRO_API;
    end;

  end;
end;

procedure ExibirAguardeProcessando;
const
  GIR: array[0..3] of Char = ('|', '/', '-', '\');
var
  vI: Integer;
begin
  Writeln;
  for vI := 0 to 22 do
  begin
    Write(#13'   Aguarde, processando... ', GIR[vI mod 4], '  ');
    Flush(Output);
    Sleep(85);
  end;
  Writeln(#13'   Aguarde, processando... ok.    ');
  Writeln;
end;

procedure ExibirTituloArcadeNasajon;
const
  SEP = '  ';
  { Letras 5x5 estilo fliperama; ordem: N A S A J O N }
  R0 = '#   #' + SEP + ' ### ' + SEP + '#### ' + SEP + ' ### ' + SEP + '#### ' + SEP + ' ### ' + SEP + '#   #';
  R1 = '##  #' + SEP + '#   #' + SEP + '#    ' + SEP + '#   #' + SEP + '    #' + SEP + '#   #' + SEP + '##  #';
  R2 = '# # #' + SEP + '#####' + SEP + ' ### ' + SEP + '#####' + SEP + '    #' + SEP + '#   #' + SEP + '# # #';
  R3 = '#  ##' + SEP + '#   #' + SEP + '    #' + SEP + '#   #' + SEP + '#  # ' + SEP + '#   #' + SEP + '#  ##';
  R4 = '#   #' + SEP + '#   #' + SEP + '#### ' + SEP + '#   #' + SEP + ' ### ' + SEP + ' ### ' + SEP + '#   #';
var
  vSaida: THandle;
  vInfo: TConsoleScreenBufferInfo;
  vAttrOriginal: Word;
begin
  vSaida := GetStdHandle(STD_OUTPUT_HANDLE);
  if (vSaida <> INVALID_HANDLE_VALUE) and GetConsoleScreenBufferInfo(vSaida, vInfo) then
    vAttrOriginal := vInfo.wAttributes
  else
    vAttrOriginal := FOREGROUND_RED or FOREGROUND_GREEN or FOREGROUND_BLUE;

  Writeln;
  SetConsoleTextAttribute(vSaida, FOREGROUND_GREEN or FOREGROUND_BLUE or FOREGROUND_INTENSITY);
  Writeln('  o    o    o    o    o    o    o    o    o    o    o    o    o  ');
  Writeln(' o  o  o  o  o  o  o  o  o  o  o  o  o  o  o  o  o  o  o  o  o  o ');

  SetConsoleTextAttribute(vSaida, FOREGROUND_RED or FOREGROUND_GREEN or FOREGROUND_INTENSITY);
  Writeln;
  Writeln(' ', R0);
  Writeln(' ', R1);
  Writeln(' ', R2);
  Writeln(' ', R3);
  Writeln(' ', R4);

  SetConsoleTextAttribute(vSaida, FOREGROUND_RED or FOREGROUND_GREEN or FOREGROUND_BLUE or FOREGROUND_INTENSITY);
  Writeln;
  Writeln('              ---  NASAJON  |  Desafio tecnico  ---');

  SetConsoleTextAttribute(vSaida, vAttrOriginal);
  Writeln;
  Writeln('  Pressione ENTER para iniciar...');
  ReadLn;
  ExibirAguardeProcessando;
end;

procedure TentarEnviarEstatisticasParaCorrecao(const pStatsJson: string);
var
  vClienteAPI: TAPIClient;
  vResposta: TPair<Integer, string>;
  vToken: string;
  vUrl: string;
  vConfirmacao: string;
begin
  ImprimirEstatisticasCalculadas(pStatsJson);
  Writeln;
  Writeln('--- Antes do envio ---');
  Writeln('Acima: JSON das estatisticas que seriam enviadas no corpo do POST (campo "stats").');
  Writeln('Confira os valores antes de decidir.');

  vToken := ObterTokenAcesso;
  if not ValidarTokenAcesso(vToken) then
  begin
    Writeln;
    Writeln('ERRO: nao e possivel enviar — ACCESS_TOKEN vazio.');
    Writeln('Corrija: defina ACCESS_TOKEN (ambiente) ou ACCESS_TOKEN_IN_CODE em UMain.pas.');
    Exit;
  end;

  vUrl := ResolverUrlCorrecao;
  Writeln;
  Writeln('URL da API: ', vUrl);
  Write('Deseja realmente enviar para a API? [Y] = sim, qualquer outra tecla = cancelar: ');
  ReadLn(vConfirmacao);
  if not SameText(Trim(vConfirmacao), 'Y') then
  begin
    Writeln('Envio para a API cancelado.');
    Exit;
  end;

  Writeln;
  Writeln('--- Envio para a API ---');
  Writeln('URL: ', vUrl);
  Writeln('A enviar POST...');

  vClienteAPI := TAPIClient.Create(vUrl, vToken);
  try
    vResposta := vClienteAPI.EnviarEstatisticasParaAPI(pStatsJson);

    Writeln;
    Writeln('--- Depois do envio ---');
    Writeln('Status HTTP: ', vResposta.Key);

    if vResposta.Key = 0 then
    begin
      Writeln('ERRO: falha de rede, timeout, URL invalida ou servidor inacessivel.');
      Writeln('Detalhe (para corrigir): ', vResposta.Value);
    end
    else if (vResposta.Key >= 200) and (vResposta.Key < 300) then
    begin
      Writeln('Dados enviados para API com sucesso.');
      ExibirRespostaDaAPI(vResposta.Value);
    end
    else
    begin
      Writeln('ERRO: a API nao aceitou o pedido (HTTP ', vResposta.Key, ').');
      Writeln('Analise a resposta abaixo — token (401/403), formato JSON, ou mensagem do servidor:');
      Writeln(vResposta.Value);
    end;
  finally
    vClienteAPI.Free;
  end;
end;

procedure Run;
var
  vDiretorioDados, vCaminhoEntrada, vCaminhoSaida: string;
  vRepositorioCSV: TCSVRepository;
  vListaMunicipios: TObjectList<TMunicipio>;
  vServicoIBGE: TIBGEService;
  vLinhasResultado: TArray<TResultadoLinha>;
  vEstatisticasJsonStr: string;
begin
  ExibirTituloArcadeNasajon;

  vDiretorioDados := LocalizarPastaDados;
  vCaminhoEntrada := TPath.Combine(vDiretorioDados, 'input.csv');
  vCaminhoSaida := TPath.Combine(vDiretorioDados, 'resultado.csv');

  vRepositorioCSV := TCSVRepository.Create;

  try
    vListaMunicipios := vRepositorioCSV.Ler(vCaminhoEntrada);

    try
      vServicoIBGE := TentarCriarServicoIbgeCarregado;

      try
        EnriquecerMunicipios(vListaMunicipios, vServicoIBGE, vLinhasResultado);
        vRepositorioCSV.GravarArquivoResultado(vCaminhoSaida, vLinhasResultado);

        vEstatisticasJsonStr := TStatsService.GerarEstatisticasProcessamentoJsonString(vLinhasResultado);
        TentarEnviarEstatisticasParaCorrecao(vEstatisticasJsonStr);

      finally
        FreeAndNil(vServicoIBGE);
      end;

    finally
      FreeAndNil(vListaMunicipios);
    end;

  finally
    vRepositorioCSV.Free;
  end;
end;


end.
