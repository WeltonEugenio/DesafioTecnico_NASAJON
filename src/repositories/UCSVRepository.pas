unit UCSVRepository;

interface

uses
  System.Classes, System.SysUtils, System.IOUtils, System.Generics.Collections,
  UMunicipio, UDTO;

type
  TCSVRepository = class
  private
    function NormalizarHeader(const pDescricaoColuna: string): string;

  public
    function Ler(const pCaminho: string): TObjectList<TMunicipio>;
    procedure GravarArquivoResultado(const pCaminhoArquivo: string;
      const pArrayResultados: TArray<TResultadoLinha>);
  end;

implementation

uses
  System.Math;

function TCSVRepository.NormalizarHeader(const pDescricaoColuna: string): string;
begin
  Result := LowerCase(Trim(pDescricaoColuna));
end;


function TCSVRepository.Ler(const pCaminho: string): TObjectList<TMunicipio>;
var
  vConteudoArquivo: TStringList;
  vCabecalhos: TStringList;
  vLinhaAtual, vNomeMunicipio, vPopulacaoTexto, vSiglaUF, vPrimeiroHeader: string;
  vIndice: Integer;
  vPopulacaoNumerica: Int64;
  vColunaMunicipio, vColunaPopulacao, vColunaUF: Integer;
  vPartesDaLinha: TStringList;
  vMinimoColunasNecessarias: Integer;
begin
  Result := TObjectList<TMunicipio>.Create(True);

  if not TFile.Exists(pCaminho) then
    raise Exception.CreateFmt('Arquivo nao encontrado: %s', [pCaminho]);

  vConteudoArquivo := TStringList.Create;
  vCabecalhos := TStringList.Create;
  vPartesDaLinha := TStringList.Create;

  try
    vConteudoArquivo.LoadFromFile(pCaminho, TEncoding.UTF8);

    if vConteudoArquivo.Count = 0 then
      raise Exception.Create('CSV vazio.');

    vCabecalhos.Delimiter := ',';
    vCabecalhos.StrictDelimiter := True;
    vCabecalhos.DelimitedText := vConteudoArquivo[0];


    if (vCabecalhos.Count > 0) and (vCabecalhos[0] <> '') and (vCabecalhos[0][1] = #$FEFF) then
    begin
      vPrimeiroHeader := vCabecalhos[0];
      Delete(vPrimeiroHeader, 1, 1);
      vCabecalhos[0] := vPrimeiroHeader;
    end;

    for vIndice := 0 to vCabecalhos.Count - 1 do
      vCabecalhos[vIndice] := NormalizarHeader(vCabecalhos[vIndice]);

    vColunaMunicipio := vCabecalhos.IndexOf('municipio');
    vColunaPopulacao := vCabecalhos.IndexOf('populacao');
    vColunaUF        := vCabecalhos.IndexOf('uf');

    if (vColunaMunicipio < 0) or (vColunaPopulacao < 0) then
      raise Exception.Create('CSV precisa das colunas municipio e populacao.');

    vMinimoColunasNecessarias := Max(vColunaMunicipio, vColunaPopulacao);

    if (vColunaUF >= 0) and (vColunaUF > vMinimoColunasNecessarias) then
      vMinimoColunasNecessarias := vColunaUF;
    vMinimoColunasNecessarias := vMinimoColunasNecessarias + 1;

    vPartesDaLinha.Delimiter := ',';
    vPartesDaLinha.StrictDelimiter := True;

    for vIndice := 1 to vConteudoArquivo.Count - 1 do
    begin
      vLinhaAtual := Trim(vConteudoArquivo[vIndice]);

      if vLinhaAtual = '' then
        Continue;

      vPartesDaLinha.DelimitedText := vLinhaAtual;

      if vPartesDaLinha.Count < vMinimoColunasNecessarias then
        Continue;

      vNomeMunicipio  := Trim(vPartesDaLinha[vColunaMunicipio]);
      vPopulacaoTexto := Trim(vPartesDaLinha[vColunaPopulacao]);

      if (vColunaUF >= 0) and (vColunaUF < vPartesDaLinha.Count) then
        vSiglaUF := Trim(vPartesDaLinha[vColunaUF])
      else
        vSiglaUF := '';

      if (vNomeMunicipio = '') and (vPopulacaoTexto = '') then
        Continue;

      if vNomeMunicipio = '' then
        raise Exception.CreateFmt('Linha %d: municipio vazio.', [vIndice + 1]);

      if not TryStrToInt64(vPopulacaoTexto, vPopulacaoNumerica) then
        raise Exception.CreateFmt('Linha %d: populacao invalida: %s', [vIndice + 1, vPopulacaoTexto]);

      if vPopulacaoNumerica < 0 then
        raise Exception.CreateFmt('Linha %d: populacao negativa.', [vIndice + 1]);

      Result.Add(TMunicipio.Create(vNomeMunicipio, vPopulacaoNumerica, vSiglaUF));
    end;

  finally
    FreeAndNil(vPartesDaLinha);
    FreeAndNil(vCabecalhos);
    FreeAndNil(vConteudoArquivo);
  end;
end;

procedure TCSVRepository.GravarArquivoResultado(const pCaminhoArquivo: string;
  const pArrayResultados: TArray<TResultadoLinha>);
var
  vListaConteudo: TStringList;
  vIndice: Integer;
  vLinhaAtual: TResultadoLinha;
  vDiretorioPai: string;
  vIdIbgeTexto: string;
begin
  vDiretorioPai := ExtractFilePath(pCaminhoArquivo);

  if (vDiretorioPai <> '') and not TDirectory.Exists(vDiretorioPai) then
    TDirectory.CreateDirectory(vDiretorioPai);

  vListaConteudo := TStringList.Create;

  try
    vListaConteudo.Add('municipio_input,populacao_input,municipio_ibge,uf,regiao,id_ibge,status');

    for vIndice := 0 to High(pArrayResultados) do
    begin
      vLinhaAtual := pArrayResultados[vIndice];

      if vLinhaAtual.IdIBGE > 0 then
        vIdIbgeTexto := IntToStr(vLinhaAtual.IdIBGE)
      else
        vIdIbgeTexto := '';

      vListaConteudo.Add(Format('%s,%d,%s,%s,%s,%s,%s',
        [vLinhaAtual.MunicipioInput,
         vLinhaAtual.PopulacaoInput,
         vLinhaAtual.MunicipioIBGE,
         vLinhaAtual.UF,
         vLinhaAtual.Regiao,
         vIdIbgeTexto,
         vLinhaAtual.Status]));
    end;

    TFile.WriteAllBytes(pCaminhoArquivo,
      TEncoding.UTF8.GetPreamble + TEncoding.UTF8.GetBytes(vListaConteudo.Text));
  finally
    vListaConteudo.Free;
  end;
end;


end.
