# Notas explicativas — decisoes tecnicas

## Arquitetura

- **Separacao por pastas em `src/`:** `models`, `repositories`, `services`, `strategies`, `main` para facilitar leitura e manutencao. O `.dpr`/`.dproj` ficam na raiz de `src/` com caminhos relativos para essas pastas.
- **Enriquecimento:** interface `IEnrichmentStrategy` e implementacao `TIBGEEnrichmentStrategy` quando o IBGE carrega; se a carga falhar, gera-se resultado com `STATUS_ERRO_API` sem derrubar o programa inteiro.
- **`Run` em `UMain`:** orquestra repositorio CSV, servico IBGE, gravacao, `TStatsService` e envio HTTP; helpers extraidos para reduzir aninhamento e responsabilidades claras.

## Estatisticas e API

- **`TStatsService.GerarEstatisticasProcessamento`** monta o objeto JSON com `total_municipios`, `total_ok`, `total_nao_encontrado`, `total_erro_api`, `pop_total_ok` e `medias_por_regiao` (medias de `populacao_input` apenas para linhas com `status = OK`, por regiao).
- **`TAPIClient`** encapsula POST com corpo `{"stats": ... }`, headers `Authorization: Bearer <token>` e `Content-Type: application/json`, timeouts configurados.

## Token e envio a API

- **Confirmacao no console:** depois de mostrar o JSON das estatisticas, pergunta se deseja enviar; apenas **Y** (maiúscula ou minúscula) envia o POST; qualquer outra entrada cancela o envio.
- **Com token nao vazio e resposta Y:** o programa **envia** para a URL resolvida (`PROJECT_FUNCTION_URL` ou default). O token e a URL sao lidos **uma vez** por execucao desse passo e reutilizados no cliente HTTP, evitando inconsistencias.
- **`ValidarTokenAcesso`:** apenas confirma que o token, apos `Trim`, nao e string vazia; nao mantemos lista de placeholders no codigo para nao confundir com “varios tokens”.

## Console (UX)

- Titulo ASCII estilo arcade e animacao curta de “aguarde” apos o Enter inicial — apenas experiencia visual; nao altera regras de negocio.

## Dados e erros

- **CSV:** validacao de colunas e UTF-8 no repositorio; erros propagam com mensagem clara.
- **Rede/API:** falhas de rede aparecem com status HTTP `0` e texto de erro; respostas 2xx/4xx exibem corpo e, quando JSON, `score` e `feedback` formatados no console.

