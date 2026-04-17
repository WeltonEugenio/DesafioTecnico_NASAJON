unit UStatsService;

interface

uses
  UDTO, System.SysUtils, System.Classes, System.JSON, System.Generics.Collections, Math;

type
  TStatsService = class
  public
    { JSON limpo (sem ruido de double em ToJSON). Usar para envio HTTP e console. }
    class function GerarEstatisticasProcessamentoJsonString(const pLinhasResultados: TArray<TResultadoLinha>): string;
    class function GerarEstatisticasProcessamento(const pLinhasResultados: TArray<TResultadoLinha>): TJSONObject;
  end;

implementation

procedure OrdenarListaDeTextos(var pArrayDeTextos: TArray<string>);
var
  vIndiceI, vIndiceJ: Integer;
  vTextoTemporario: string;
begin
  for vIndiceI := 0 to High(pArrayDeTextos) - 1 do
  begin
    for vIndiceJ := vIndiceI + 1 to High(pArrayDeTextos) do
    begin
      if CompareStr(pArrayDeTextos[vIndiceI], pArrayDeTextos[vIndiceJ]) > 0 then
      begin
        vTextoTemporario := pArrayDeTextos[vIndiceI];
        pArrayDeTextos[vIndiceI] := pArrayDeTextos[vIndiceJ];
        pArrayDeTextos[vIndiceJ] := vTextoTemporario;
      end;
    end;
  end;
end;

function EscaparChaveJson(const pChave: string): string;
begin
  Result := StringReplace(pChave, '\', '\\', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '\"', [rfReplaceAll]);
end;

{ Media com 2 casas decimais (arredondamento em centesimos), alinhado ao enunciado sec. 5/6. }
function MediaPopulacaoDuasCasasDecimais(const pSoma: Int64; const pQuantidade: Integer): Double;
var
  vCentesimos: Int64;
begin
  Result := 0;
  if pQuantidade <= 0 then
    Exit;
  vCentesimos := Round((pSoma / pQuantidade) * 100);
  Result := vCentesimos / 100;
end;

class function TStatsService.GerarEstatisticasProcessamentoJsonString(const pLinhasResultados: TArray<TResultadoLinha>): string;
var
  vIndice, vContadorInterno, vQuantidadeItensRegiao: Integer;
  vLinhaAtual: TResultadoLinha;
  vTotalSucesso, vTotalNaoEncontrado, vTotalErroApi: Integer;
  vSomaPopulacaoSucesso: Int64;
  vDicionarioPorRegiao: TDictionary<string, TList<Int64>>;
  vChavesRegioes: TArray<string>;
  vNomeRegiao: string;
  vListaPopulacoes: TList<Int64>;
  vSomaPopulacaoRegiao: Int64;
  vMediaPopulacao: Double;
  vParRegiao: TPair<string, TList<Int64>>;
  vFs: TFormatSettings;
  vSbMedias: TStringBuilder;
  vPrimeiraRegiao: Boolean;
  vTextoMedia: string;
begin
  vFs := TFormatSettings.Invariant;

  vDicionarioPorRegiao := TDictionary<string, TList<Int64>>.Create;
  vSbMedias := TStringBuilder.Create;
  try
    vTotalSucesso := 0;
    vTotalNaoEncontrado := 0;
    vTotalErroApi := 0;
    vSomaPopulacaoSucesso := 0;

    for vIndice := 0 to High(pLinhasResultados) do
    begin
      vLinhaAtual := pLinhasResultados[vIndice];

      if vLinhaAtual.Status = STATUS_OK then
      begin
        Inc(vTotalSucesso);
        Inc(vSomaPopulacaoSucesso, vLinhaAtual.PopulacaoInput);

        if vLinhaAtual.Regiao <> '' then
        begin
          if not vDicionarioPorRegiao.TryGetValue(vLinhaAtual.Regiao, vListaPopulacoes) then
          begin
            vListaPopulacoes := TList<Int64>.Create;
            vDicionarioPorRegiao.Add(vLinhaAtual.Regiao, vListaPopulacoes);
          end;

          vListaPopulacoes.Add(vLinhaAtual.PopulacaoInput);
        end;
      end
      else if vLinhaAtual.Status = STATUS_NAO_ENCONTRADO then
        Inc(vTotalNaoEncontrado)
      else if vLinhaAtual.Status = STATUS_ERRO_API then
        Inc(vTotalErroApi)
      else if vLinhaAtual.Status = STATUS_AMBIGUO then
        Inc(vTotalNaoEncontrado);
    end;

    vSbMedias.Append('{');
    vPrimeiraRegiao := True;
    vChavesRegioes := vDicionarioPorRegiao.Keys.ToArray;
    OrdenarListaDeTextos(vChavesRegioes);

    for vNomeRegiao in vChavesRegioes do
    begin
      vListaPopulacoes := vDicionarioPorRegiao[vNomeRegiao];
      vQuantidadeItensRegiao := vListaPopulacoes.Count;

      if vQuantidadeItensRegiao = 0 then
        Continue;

      vSomaPopulacaoRegiao := 0;
      for vContadorInterno := 0 to vQuantidadeItensRegiao - 1 do
        Inc(vSomaPopulacaoRegiao, vListaPopulacoes[vContadorInterno]);

      vMediaPopulacao := MediaPopulacaoDuasCasasDecimais(vSomaPopulacaoRegiao, vQuantidadeItensRegiao);
      vTextoMedia := FormatFloat('0.00', vMediaPopulacao, vFs);

      if not vPrimeiraRegiao then
        vSbMedias.Append(',');
      vPrimeiraRegiao := False;

      vSbMedias.Append('"').Append(EscaparChaveJson(vNomeRegiao)).Append('":').Append(vTextoMedia);
    end;

    vSbMedias.Append('}');

    Result := Format(
      '{"total_municipios":%d,"total_ok":%d,"total_nao_encontrado":%d,"total_erro_api":%d,"pop_total_ok":%d,"medias_por_regiao":%s}',
      [Length(pLinhasResultados), vTotalSucesso, vTotalNaoEncontrado, vTotalErroApi, vSomaPopulacaoSucesso, vSbMedias.ToString]);

  finally
    for vParRegiao in vDicionarioPorRegiao do
      vParRegiao.Value.Free;
    vDicionarioPorRegiao.Free;
    vSbMedias.Free;
  end;
end;

class function TStatsService.GerarEstatisticasProcessamento(const pLinhasResultados: TArray<TResultadoLinha>): TJSONObject;
var
  vJson: string;
begin
  vJson := GerarEstatisticasProcessamentoJsonString(pLinhasResultados);
  Result := TJSONObject.ParseJSONValue(vJson) as TJSONObject;
  if Result = nil then
    raise Exception.Create('Falha ao montar JSON de estatisticas.');
end;

end.
