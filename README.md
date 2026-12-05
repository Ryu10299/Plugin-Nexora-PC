# Nexora Plugin PC 3.3.0 — sem pastas

Extraia o ZIP e envie todos os arquivos juntos para a raiz do repositorio GitHub. Nao e necessario criar nenhuma pasta. Existe somente um version.json.

## Arquivos
- version.json: versao, destinos dos componentes e hashes das fontes.
- InstalarNasPlaces.lua: instalador offline completo, com as fontes embutidas.
- Os outros arquivos .lua: componentes individuais, todos na raiz.
- GUIA_TELEPORTE.txt: configuracao, permissoes e testes.
- VERIFICACAO.txt: limites da verificacao estatica.

## Instalar nas places
1. Abra a place no Roblox Studio e pare o Play/Run.
2. Copie todo o conteudo de InstalarNasPlaces.lua e execute na Command Bar / Barra de comandos. Nao coloque o instalador em um Script do jogo.
3. Confira ReplicatedStorage > TeleportConfig. Preencha os PlaceIds 3 a 7 e configure os UserIds autorizados se desejar restringir o teleporte.
4. Publique e repita em todas as places da mesma experiencia.

O instalador age somente na place aberta, faz backup dos componentes substituidos em ServerStorage e preserva TeleportConfig existente. Nao publica nem atualiza automaticamente places pelo GitHub.

## Persistencia da ficha
O codigo usa OrdemFichas_v2 e a chave ficha_USERID, compartilhados entre places da MESMA experiencia. Confirma o salvamento antes do teleporte. Instale as versoes atualizadas em todas as places. Nao houve teste funcional ao vivo no Roblox; siga GUIA_TELEPORTE.txt para validar.

## Atualizacoes do repositorio
O instalador usa fontes embutidas: editar um arquivo .lua individual nao altera automaticamente o instalador. Em uma nova distribuicao, atualize tambem o instalador, os hashes e a versao. version.json e um manifesto proprio do pacote, nao um atualizador automatico ou padrao oficial Roblox.

Se o instalador nao puder editar Source no Studio, instale manualmente os componentes individuais nos destinos informados em version.json.
