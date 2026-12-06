# Nexora PC 3.3.2 — plugin atualizador do GitHub

Repositorio configurado: Ryu10299/Plugin-Nexora-PC, branch main.

## PRIMEIRO: atualizar o GitHub
Extraia este ZIP e envie todos os arquivos juntos para a raiz da branch main, substituindo os arquivos anteriores. Nao ha pastas e existe apenas um version.json. Este pacote inclui os 17 componentes e as correcoes de confirmacao de papel, camera independente e avisos de teleporte.
O envio precisa incluir version.json e os scripts da mesma distribuicao. Arquivo ou hash ausente impede a instalacao; nao ha fallback silencioso para fontes antigas embutidas.
Pode remover os antigos InstalarNasPlaces.lua e Nexora_Instalador_Plugin.lua/rbxmx do repositorio para evitar confusao: eram instaladores offline. O novo arquivo usado como plugin e Nexora_Plugin_GitHub.lua.

## SALVAR O PLUGIN UMA VEZ
Desative/remova os plugins Nexora offline anteriores em Manage Plugins. Fora do Play, importe o arquivo Nexora_Plugin_GitHub.rbxmx entregue separadamente, salve o Script como plugin local e remova o Script original da place. Alternativamente, copie todo Nexora_Plugin_GitHub.lua em um Script e salve como plugin local.
Na aba Plugins, use Nexora GitHub > Verificar GitHub para consultar a versao, ou Instalar/Atualizar para baixar e instalar. Veja progresso e erros em Output/Saida. Autorize acesso HTTP e edicao de scripts caso o Studio solicite. Se aparecer erro de HTTP desativado, confira as configuracoes de seguranca HTTP da experiencia e permissoes do plugin; nao exponha tokens GitHub.

## COMO FUNCIONA
Ao clicar, resolve o commit atual de main, baixa version.json desse commit e baixa os 17 arquivos Lua do mesmo commit. Verifica hashes SHA-256 e caminhos/classes/destinos esperados. Prepara todos os componentes antes de substituir, preserva TeleportConfig e faz backup dos scripts antigos em ServerStorage. Nao executa os arquivos baixados no contexto do plugin nem usa loadstring.
O hash confere consistencia com o manifesto, nao autentica o autor de uma alteracao: proteja sua conta/repositorio e revise o codigo que publicar.
O plugin NAO baixa nem executa o instalador offline do repositorio. Instala os arquivos individuais listados no manifesto.

## NOVAS ATUALIZACOES
Para mudar scripts, publique os arquivos alterados, atualize seus hashes SHA-256 em version.json e incremente version. Depois clique Instalar/Atualizar na place aberta. Nao precisa trocar este plugin para mudar os 17 componentes existentes. Novos nomes/componentes ou um novo formato de manifesto exigem adaptar o plugin.
O plugin consulta apenas ao clicar; nao modifica a place automaticamente em segundo plano. Verificar GitHub consulta o manifesto/versao, sem baixar todos os scripts nem testar funcionamento.

## TODAS AS PLACES
Use o mesmo plugin em cada place e publique cada uma. Ele nao abre nem publica as sete places automaticamente. Em TeleportConfig, confira IDs 1/2, preencha IDs 3 a 7 e configure seus administradores. As configuracoes locais existentes sao preservadas, mesmo se o arquivo de configuracao do GitHub mudar.
As fichas usam OrdemFichas_v2, chave ficha_USERID, entre places da mesma experiencia. O teleporte exige Roblox publicado, nao Play do Studio. Shift+1 estando na place 1 nao muda de destino; use Shift+2 para ir a place 2.

## VERIFICACAO
Sintaxe Lua e estrutura do modelo verificadas; SHA-256 comparado com vetores de referencia. Os fluxos de instalacao podem ser verificados com simulacao local, mas isso nao substitui teste no Studio. Nao houve teste HTTP/Source/TeleportService/DataStore em Roblox ao vivo.
