# Especificação de produto · revisão 2

[D] identifica decisões reservadas ao mantenedor. O estado das decisões consta em STATUS.md.

## Referências e alcance

| Referência | O que aproveitar | Onde fica a responsabilidade |
|---|---|---|
| [BigLinux Parental Controls](https://github.com/biglinux/big-parental-controls) | Conta supervisionada, horários, cota, aplicativos, filtro e transparência | Apenas referência funcional. Toda implementação é independente |
| [GNOME Parental Controls](https://help.gnome.org/gnome-help/parental-controls.html) | Execução, instalação e classificação por idade | Avaliar integração direta com malcontent em fase posterior |
| [Timekpr-nExT](https://itsfoss.com/timekpr-next/) | Separar janela permitida de orçamento de tempo | Implementar cálculo próprio. A primeira versão cobre janelas |
| [Noctalia](https://docs.noctalia.dev/noctalia/v5.4.1/plugins/) | Widget, painel e serviço Luau | Apresentação por sessão |

## Arquitetura [D]

A decisão de independência substitui a proposta inicial de consumir o aplicativo e o daemon do BigLinux. Nenhum componente dele deve integrar o caminho de instalação, execução ou testes.

1. O administrador define uma política semanal por UID no sistema. O [contrato v1](COMPATIBILITY.md) é compartilhado pelos dois pacotes.
2. Um serviço Luau do Noctalia identifica a conta em uso e lê sua política. O modelo valida o formato e calcula a posição atual na agenda pelo relógio local.
3. O painel e o widget recebem estado em memória. A interface não recebe credenciais nem edita políticas.
4. O monitor opcional opera fora do shell e solicita o bloqueio via logind. Separar consulta da própria conta e operações administrativas autorizadas. O serviço deverá confirmar a aplicação de cada regra antes de a interface indicá-la como efetiva.

## Licença e empacotamento [D]

O código original usa MIT, conforme a [licença do Noctalia](https://github.com/noctalia-dev/noctalia/blob/main/LICENSE). Preservar a autoria do código independente e não incorporar código do BigLinux.

O repositório deve fornecer exclusivamente os dois formatos abaixo, com a mesma versão do plugin, o mesmo conjunto de recursos e o arquivo LICENSE. Ambos devem declarar as dependências e documentar a ativação dos serviços necessários.

| Sistema | Arquivos na raiz | Verificação em ambiente limpo |
|---|---|---|
| NixOS | flake.nix e flake.lock com pacote padrão | nix flake check e nix build, seguidos de teste em VM NixOS |
| Arch Linux | PKGBUILD | Construir com makepkg em chroot limpo e testar o pacote em VM Arch |

Validar nas duas distribuições os caminhos de instalação, a descoberta do plugin, a leitura de políticas e a integração de sessão. Registrar dependências ausentes como bloqueios antes de prometer instalação funcional.

## Estado do painel

Distinguir carregamento, indisponibilidade, formato incompatível, ausência explícita de supervisão e conta supervisionada. Para esta última, distinguir dia sem janela, espera pelo início, janela em curso e horário encerrado. Retirar a contagem após falha e descartar respostas antigas. Atualizar ao carregar, ao abrir o painel, na retomada e a cada cinco segundos.

Se a janela terminar em 15 minutos e houver 42 de cota, mostrar o limite mais próximo e manter o saldo nos detalhes. Exigir medição efetiva para mostrar saldo. Não projetar consumo durante suspensão.

## Privacidade e acesso [D]

Sem telemetria ou histórico próprio. Não registrar respostas brutas, nomes, idade, aplicativos utilizados ou destinos de rede. Não enviar dados reais aos agentes. Mostrar o estado da coleta separado do estado da supervisão. Explicar o que o responsável pode consultar somente quando confirmado. Manter exportação e exclusão no aplicativo administrativo. Não implementar sinalização etária própria, captura de tela, leitura de mensagens ou monitoramento remoto.

A barra admite modo discreto com ícone e rótulo acessível. Detalhes aparecem apenas no painel aberto da sessão. Exigir teclado, foco visível, texto além da cor, tradução pt-BR e inglês, pluralização e teste em escala de 200%.

## Critérios de aceite

| ID | Ensaio com contas fictícias | Resultado exigido |
|---|---|---|
| A1 | Comparar duas contas com regras distintas | Cada painel corresponde à própria conta e não expõe dados da outra |
| A2 | Resposta explícita sem supervisão, arquivo ausente, demora e JSON inválido | Quatro casos testados, falhas nunca aparecem como ausência de regras |
| A3 | Saldo ausente, zero, 59 s, janela anterior à cota, meia-noite e retomada | Ausência distinta de zero, menos de um minuto legível, atualização sem saldo antigo |
| A4 | Reiniciar o shell em VM durante uma janela de teste | Política continua sob responsabilidade do serviço, sem alteração pelo plugin |
| A5 | Comparar aplicativo nativo, Flatpak, instalação e classificação | Matriz registra efeito observado por tipo, sem prometer cobertura universal |
| A6 | Comparar estado da rede com diagnóstico do sistema em duas contas | Escopo registrado por conta. Filtro DNS nunca apresentado como garantia sobre conteúdo |
| A7 | Histórico ligado, desligado e desconhecido | Texto coerente com a origem, sem dados pessoais nos logs do plugin |
| A8 | Navegar por teclado, ampliar e alternar idiomas | Toda ação alcançável, sem truncar avisos ou depender de cor |
| A9 | Cancelar autenticação administrativa em VM | Nenhuma mudança de regra ou credencial no plugin |

Na versão 0.2 testar A1 a A4 e A8, incluindo cota e ausência de serviço. Os demais critérios permanecem para as etapas de aplicação de políticas. Testar unidades com relógio e serviço simulados. Executar integração apenas em VMs descartáveis com instantâneo anterior. Registrar versões, resultado esperado, observado e limitações. Uma capacidade sem evidência fica fora da lista de recursos suportados.
