# Monitor de horários e cota diária · 0.2.0 experimental

O monitor é independente do Noctalia. Opera em Linux com systemd-logind e Python 3. A instalação preserva as agendas informativas da versão anterior. **O responsável deve habilitar tanto o serviço como a aplicação por conta.** Não há encerramento forçado da sessão, fechamento de programas ou descarte automático de documentos.

## Configuração em VM de teste

Reserve uma conta administrativa separada para recuperação. Use contas comuns fictícias e um instantâneo da VM. Não reutilize um UID de outra conta com configuração anterior.

Em NixOS, importe o módulo conforme o README e defina explicitamente os dois níveis de ativação.

~~~nix
services.noctalia-parental-controls = {
  enable = true;
  service.enable = true;
  policies."1000" = {
    supervised = true;
    enforce = true;
    dailyMinutes = 90;
    schedule.mon = { start = "08:00"; end = "20:00"; };
  };
};
~~~

Em Arch Linux, o pacote inclui a unidade noctalia-parental-controls.service. O administrador cria o arquivo /etc/noctalia-parental-controls/1000.json e habilita a unidade na VM com `systemctl enable --now noctalia-parental-controls.service`. Manter o diretório e seus arquivos sob controle exclusivo de root. Os documentos de política são públicos, sem segredos.

~~~json
{
  "version": 1,
  "supervised": true,
  "enforce": true,
  "dailyMinutes": 90,
  "schedule": {
    "mon": { "start": "08:00", "end": "20:00" }
  }
}
~~~

Neste exemplo somente segunda-feira tem uma janela. **Em todos os outros dias, o serviço solicita bloqueio em cada verificação de sessão elegível desbloqueada.** Preencher cada dia desejado conforme o [contrato semanal](COMPATIBILITY.md). Janela com início 00:00 e fim 24:00 permite o dia completo, sujeita à cota.

## Regras

- O monitor considera nomes de arquivo com UID decimal canônico de 1000 a 4294967294, exceto 65534. Exige versão 1, supervised e enforce iguais a true e agenda válida. Omitir enforce mantém a agenda informativa. Arquivos ausentes, incompreensíveis ou incompatíveis não autorizam ações.
- dailyMinutes é opcional, aceita inteiro de 1 a 1440 e requer enforce. Sem cota, só a janela semanal determina o pedido de bloqueio e nenhum novo consumo é medido.
- Aproximadamente a cada cinco segundos, o serviço consulta por loginctl as sessões da conta configurada. Considera sessões gráficas locais X11 ou Wayland de classe user, ativas, com UID correspondente e LockedHint indicando tela desbloqueada.
- Fora de uma janela ou quando o saldo chega a zero, o serviço pede bloqueio pelo logind para cada sessão elegível. Repete enquanto continuar observando sessão desbloqueada. Se uma sessão falhar na consulta ou no pedido, o monitor continua atendendo às demais e descarta o instantâneo desse ciclo para evitar indicar sucesso parcial. Uma solicitação aceita não comprova bloqueio. É necessário um bloqueador de tela integrado ao logind. A qualidade da medição depende de LockedHint. O monitor não controla login, sessões remotas, console de texto ou programas executados em segundo plano.
- O relógio civil local determina data e janela, inclusive em mudanças de horário. O saldo considera segundos monotônicos entre duas amostras elegíveis consecutivas do mesmo dia, uma única vez por conta mesmo com várias sessões. Tempo ocioso com tela desbloqueada conta. Suspensão não consome segundos monotônicos. Primeiro intervalo, transições e lacunas acima de 15 segundos não são extrapolados. A medição é aproximada e recomeça no novo dia local.
- Alterações de configuração entram na próxima consulta. O serviço precisa de logind disponível, política válida e armazenamento funcional. Em falhas a aplicação pode ficar interrompida. Esta versão requer validação no ambiente alvo antes de uso regular.

## Dados e interface

O único estado persistente de consumo é /var/lib/noctalia-parental-controls/UID.json em diretório privado, com data e total de segundos. O último registro é substituído quando ocorre medição em uma data diferente e permanece até nova medição ou remoção administrativa. Não há série histórica, gravação de aplicativos, destinos de rede ou envio externo.

O painel lê somente o instantâneo da própria conta em /run/noctalia-parental-controls/UID.json. A cópia é substituída atomicamente com modo 0400 e titular correspondente à conta. É destinada apenas à exibição e nunca usada pelo monitor para tomar decisões. O contrato contém version 1, observedAt em segundos Unix, date local AAAA-MM-DD, requested booleano e, quando há cota, dailyMinutes e remainingSeconds. O painel só apresenta saldo válido para a data e cota atuais com amostra de até 20 segundos na consulta. O aviso de solicitação de bloqueio é distinto da confirmação de aplicação. O serviço não implementa desbloqueio ou privilégios administrativos no painel.

### Coleta local no painel · A7 parcial

Em todos os estados, inclusive durante o carregamento e após falhas, a seção **Avisos** informa que o plugin não guarda histórico de atividades. O painel usa o mesmo saldo validado da cota para indicar que o serviço mede tempo de tela desbloqueada e salva localmente a data e o total diário. Saldo zero também confirma a medição. O monitor grava esse registro antes de publicar o saldo.

Sem saldo válido, a medição fica sem confirmação. Uma política sem cota não solicita nova medição, mas também não comprova que registros anteriores tenham sido apagados. A supervisão e os pedidos de bloqueio por si só não confirmam coleta. O contrato atual não informa se outros sistemas mantêm histórico nem o que o responsável pode consultar. Os casos de histórico opcional ligado e desligado de A7 continuam pendentes.

## Verificação

Execute `python3 -B -m unittest discover -s tests` e `lua tests/test.lua` na raiz. Os testes simulam logind, tempo e arquivos em diretório temporário. Para validação real use VMs descartáveis em ambas as distribuições. Compare duas contas, uma sem aplicação de regras. Observe o limite da janela, esgotamento de cota, suspensão, troca de dia, reinício do shell e preservação de documentos. Registre separadamente pedido do monitor, resposta do bloqueador e estado informado pelo logind. Não use dados pessoais.
