# Compatibilidade e contrato local · 0.2

## Escopo

O projeto é independente do BigLinux. Não requer conta, daemon, helper, pacote, arquivo, código ou serviço D-Bus daquele projeto. O transporte proposto inicialmente foi descartado antes da distribuição. A versão 0.2 mantém a agenda informativa como padrão. O [monitor opcional](SERVICE.md) processa somente políticas com aplicação explícita.

| Camada | Evidência local em 29/12/2026 | Limites |
|---|---|---|
| Noctalia 5.8.0 | Árvore local, docs/user/plugins/development/runtime-api.mdx e src/scripting/plugin_catalog.cpp. A API permite executar um vetor de argumentos, ler arquivos e compartilhar estado em memória. A fonte path descobre subdiretórios com manifesto | Interface gráfica ainda sem ensaio em sessão real |
| NixOS 27.05.20261226.08188e7 | Nix 2.35.6 e nixpkgs 08188e72276848880a783b2a36619fe3766f3173 | Sem VM ou acesso ao daemon de builds |
| Arch Linux | Receita para makepkg | Sem makepkg ou chroot Arch no ambiente |

## Política v1

A origem é /etc/noctalia-parental-controls/UID.json, onde UID é o número decimal da conta da sessão, obtido com id -u. O plugin não aceita nome ou identificador escolhido pela interface. A configuração é administrada pelo sistema. Reservar a escrita ao administrador. Em NixOS o conteúdo gerado pelo Nix pode ser lido por outros usuários da máquina. Não incluir segredos ou dados pessoais. A seleção por UID reduz a exposição na interface e não assegura sigilo do arquivo.

| Campo | Contrato |
|---|---|
| version | Número 1 |
| supervised | Booleano obrigatório. Só false explícito identifica uma conta sem supervisão |
| schedule | Para conta supervisionada, objeto com no máximo uma janela por dia. Chaves mon, tue, wed, thu, fri, sat e sun |
| enforce | Booleano opcional, desativado por padrão. Requer supervisão e serviço ativo para aplicar as regras |
| dailyMinutes | Cota opcional entre 1 e 1440 minutos inteiros para políticas com enforce ativo |
| start | Início inclusivo no relógio local, de 00:00 a 23:59 |
| end | Fim exclusivo, posterior ao início. Admite 24:00 |

Dia omitido significa dia sem janela prevista. Para representar uma janela atravessando a meia-noite, dividir em dois dias no limite de 24:00 e 00:00. O tempo até o fim da janela não mede minutos de uso. A agenda usa a hora civil local, inclusive em dias de mudança de fuso ou horário de verão.

## Roteiro de validação gráfica

Em cada VM descartável, registrar versão, arquitetura e resultado. Usar duas contas fictícias com horários diferentes. Verificar a barra e o painel antes, durante e após uma janela, na virada do dia e na retomada da sessão. Comparar ausência de arquivo, JSON inválido e declaração explícita de conta não supervisionada. Alternar pt-BR e inglês, modo discreto e escala de 200%. Testar teclado e foco. Registrar falhas sem anexar dados de usuários reais.
