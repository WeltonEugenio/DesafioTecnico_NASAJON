# Desafio Tecnico Nasajon

Console em Delphi que le `data/input.csv`, enriquece municipios (IBGE quando disponivel), grava `data/resultado.csv`, calcula estatisticas em JSON e envia por POST para a Edge Function de correcao.

## Como rodar

1. Abrir `src/DesafioTecnicoNasajon.dproj` no Delphi (Win32).
2. Colocar `input.csv` na pasta `data` (ou ajustar caminhos; o executavel procura `data` relativo ao `.exe`).
3. **Token e URL da API (correcao):**
   - Definir variavel de ambiente `ACCESS_TOKEN` com o Bearer token **ou**
   - Preencher a constante `ACCESS_TOKEN_IN_CODE` em `src/main/UMain.pas` (so e usada se `ACCESS_TOKEN` estiver vazio).
   - Opcional: `PROJECT_FUNCTION_URL` — se vazio, usa o default em `UAPIClient.pas`.
4. Compilar e executar (F9). No fim, o console pede Enter para fechar.

Com token nao vazio, o programa **pergunta** se deseja enviar (`Y` = envia POST; outra resposta = cancela). Nao ha `SKIP_EDGE`.

## Saidas

- `data/resultado.csv` — linhas processadas.
- Console — estatisticas em JSON; se confirmar envio com **Y**, status HTTP e `score` / `feedback` quando a API responde.

Detalhes de desenho do codigo: ver `NOTAS_EXPLICATIVAS.md`.
