# OweMe: proposta de redesign

Este documento propõe um redesenho do **OweMe**, o app Flutter deste repositório que anota quem te deve dinheiro. Ele vem junto com **42 pranchetas** (telas desenhadas) num canvas de design. O script `docs/design/gerador/gen_canvas.py` gera as pranchetas em `build/design/canvas/project/`, uma pasta ignorada pelo git. Cada seção cita o print do app atual (`NN-….png`, tirado antes do redesign e guardado em `docs/design/prints-app-atual/`) ou a prancheta nova (`Nome.dc.html`) a que se refere.

Esta é a **rodada 3**: incorpora os 7 ajustes de design e as 3 funcionalidades novas que o Jan pediu depois de revisar a rodada 2. O que as rodadas anteriores decidiram continua valendo, salvo onde a tabela abaixo diz o contrário.

---

## Rodada 3: o que mudou e por quê

| # | Pedido do Jan | O que eu fiz |
|---|---|---|
| 1 | O Fraunces ficou estranho | Comparei 3 fontes sem serifa nos cartões da Home e da Pessoa, nos modos claro e escuro (`FontesComparacao`): Inter, Manrope e Space Grotesk. Eu tinha recomendado Manrope; **o Jan decidiu pela Inter (A)**, e o app fica numa fonte só. Para o número continuar sendo o destaque do cartão, a Inter dos números grandes ganhou 4 px a mais, o desenho de tamanho grande da fonte, letras 2% mais juntas, algarismos de largura fixa e um "R$" menor e mais leve. **Peso decidido: 700.** Foram três tentativas: 800 (pesado demais), 600 (leve demais) e 700, que ficou. A faixa de pesos em `FontesComparacao` mostra 500, 600, 700 e 800 lado a lado, com o 700 marcado. Aplicada em todas as telas (seção 4.2). |
| 2 | Passo 1: a barra de progresso está feia; os tipos têm que estar na tela, com "Me deve" marcado | A barra de 4 pedaços saiu. Depois de uma segunda tentativa que também não agradou ("Passo 1 de 3" com pontinhos), o indicador virou **os 3 passos com nome** (Valor · Descrição · Confira), escolhido numa prancheta com 3 propostas (`PassosComparacao`). Os tipos viraram **3 botões lado a lado**, como os atalhos da Home atual (`20`): **Me deve** · Eu devo · Me pagou, com Me deve marcado à esquerda. Trocar de tipo custa **1 toque** (antes, 2). A folha `AnotarTipo` saiu. |
| 3 | "Continuar" fixo no rodapé | Em todos os passos, o botão fica no rodapé, com 16 px em volta e a área segura embaixo, que é exatamente o `OweMeBottomActionArea` da #51. As telas estão desenhadas com o teclado fechado; com ele aberto, o botão sobe e fica logo acima do teclado (seção 3.3). |
| 4 | Cores: tabela de tokens; passos 1 e 2 no escuro; depois, laranja no lugar do vermelho | **Decidido: C, verde + laranja vivo.** "Contra você" passou a ser laranja (`#C2410C`; no escuro, `#FB923C`), com os mesmos valores de `CoresComparacao`; passa de 4,5:1 em todos os fundos de texto, sem ajuste de tom. **Erro e excluir continuam vermelhos** (`#D32F2F`; no escuro, `#F87171`), separados do laranja, para "você deve para Marcos" não ser lido como erro (seção 4.1). A seção 4.1 agora tem a **tabela completa, token a token, nos dois modos, com o contraste medido**. Pranchetas novas: `AnotarValorEscuro` e `AnotarDescricaoEscuro`. |
| 5 | Favoritar na própria tela de descrição | **Estrela ao lado do campo**, como no app atual (`08`). Cinza e vazada: o texto ainda não é favorita. Azul e cheia: já é; tocar de novo desfavorita. Prancheta nova: `AnotarDescricaoEstrela`. |
| 6 | Manter o "Confira" | Mantido, com o cabeçalho e o rodapé novos e uma linha a mais, "Repetir" (funcionalidade C). |
| 7 | "Continuar com 'descrição'" quebra com texto longo | Rótulo fixo: **"Continuar"**, em todos os estados. O "(opcional)" no rótulo do campo já diz que dá para seguir sem descrição. |
| A | Copiar o saldo para mandar no WhatsApp | **Ícone de copiar ao lado do número do saldo**, com área de toque de 48 px. Copia o texto **"R$ 95,00"**. Ao tocar, o ícone vira ✓ por cerca de 2 segundos e aparece o aviso "Valor copiado". Prancheta nova: `PessoaCopiado` (seção 3.7). *(Começou como um botão "Copiar" abaixo do cartão; virou ícone na revisão do Jan.)* |
| B | Histórico melhor, com separador por mês | **Meses como separadores**, cada um com o total anotado no mês. Meses antigos ficam recolhidos numa linha. Prancheta nova: `PessoaHistorico`, com 3 meses (seção 3.7). |
| C | Anotação que se repete todo mês | Uma linha **"Repetir"** no Confira abre uma folha com 3 opções: não repetir, sem data para acabar, ou por N meses. Cada mês vira uma anotação de verdade, criada quando o app abre. Ícone ↻ no histórico, tela "Repetições" por pessoa, e duas regras simples: **editar a repetição muda só as próximas; editar uma anotação muda só ela**. 5 pranchetas novas (seção 3.7). |

**Decisões do Jan nesta rodada:** cor C (verde + laranja vivo, vermelho só para erro e excluir) e fonte Inter, peso 700 nos números grandes. As duas já estão em todas as pranchetas, nos modos claro e escuro.

**Quatro correções do Jan depois de revisar a rodada 3** (o resto ele aprovou):

| # | Pedido | O que mudou |
|---|---|---|
| 1 | Tirar a faixa "Ficaram quites em …" do histórico | Saiu de todas as telas de pessoa. Ficam os separadores de mês e o "anotado no mês". |
| 1b | Tirar também o "em aberto desde 5 de dezembro" do cartão de saldo | Saiu de todas as telas de pessoa, claro e escuro. Usava o mesmo cálculo da faixa (a última vez em que o saldo zerou), e o Jan prefere não ter essa lógica. Sem a linha, o cartão da Pessoa voltou a ter **116 px** de altura fixa (eram 136): frase de 20 px + número de 56 px, com cerca de 19 px de folga em cima e embaixo. Continua com altura fixa e pronto para o carrossel. Com isso, o histórico não tem mais nenhum cálculo de saldo acumulado: só agrupa por mês e soma. |
| 2 | Um indicador de passos mais bonito (nem a barra, nem os pontinhos) | Prancheta nova `PassosComparacao`, com 3 propostas no cabeçalho do passo 1, claro e escuro: **A, passos com nome**; B, anel de progresso; C, linha contínua. **Recomendei e apliquei A** em todos os passos e variações (seção 3.3). O título do cabeçalho passou a ser sempre "Nova anotação", e o nome do passo, inclusive "Confira", fica no indicador. |
| 3 | Ordem dos tipos: Me deve, Eu devo, Me pagou | Aplicada, com "Me deve" marcado à esquerda, onde a leitura começa. Ele vem marcado e quase nunca é tocado; o tipo mais tocado passa a ser "Me pagou" (uma vez por mês), que agora fica à direita, sob o polegar. **"Eu paguei", se aprovado, entra no fim, à direita** (confirmado): dívidas à esquerda, pagamentos à direita. |
| 4 | "Com quem?" não faz sentido | O rótulo virou **uma pergunta que acompanha o tipo**: "Quem te deve?", "Para quem você deve?", "Quem te pagou?", "Para quem você pagou?". O erro virou "Escolha uma pessoa." (seção 3.3). |

**Mais três mudanças do Jan, na tela da pessoa e no pagamento:**

| # | Pedido | O que mudou |
|---|---|---|
| 5 | Tirar o botão "Receber pagamento" da tela da pessoa | Saiu de todas as telas de pessoa (e o "Registrar que paguei" da página do Marcos também). O fechamento do mês passa pelo fluxo normal: **Anotar → Me pagou → Tudo → Continuar → Anotar**, 5 toques sem digitar a partir da página da pessoa (eram 3 com o atalho; seção 3.5). Os links do protótipo agora chegam ao pagamento pelo botão "Me pagou" do passo 1. |
| 6 | O valor do pagamento começa vazio | Ao marcar "Me pagou", o campo de valor fica vazio. Entre avisar a pessoa e ela pagar, surgem contas novas, então o valor pago muitas vezes não é o saldo de hoje, e começar preenchido obrigava a apagar. **O chip "Tudo: R$ 95,00" continua** ao lado do valor e quita tudo com 1 toque, também no fluxo normal. **Vindo da Home, sem pessoa escolhida, o chip não aparece**; uma linha embaixo do valor avisa "Escolha quem te pagou: aparece o 'Tudo'", e o chip surge assim que a pessoa é escolhida (prancheta nova `AnotarPagouSemPessoa`). |
| 7 | Copiar vira um ícone ao lado do saldo | O botão "Copiar" saiu. No lugar, um ícone cinza de 20 px logo depois do número, com área de toque de 48 × 48 px. Ao tocar: ✓ azul por cerca de 2 segundos e o aviso curto "Valor copiado" (`PessoaCopiado`). Se o cartão virar carrossel, o ícone vai junto com a página do saldo. Complemento, sem desenho: tocar e segurar no próprio número também copia (seção 3.7). |

**Prancheta removida:** `AnotarTipo` (a lista de tipos virou os 3 botões do passo 1).
**Pranchetas novas (13):** `PassosComparacao`, `AnotarPagouSemPessoa`, `FontesComparacao`, `PessoaHistorico`, `PessoaCopiado`, `AnotarDescricaoEstrela`, `AnotarRepeticao`, `AnotarResumoRepete`, `PessoaRepeticoes`, `EditarRepeticao`, `EditarOcorrencia`, `AnotarValorEscuro`, `AnotarDescricaoEscuro`.
**Pranchetas alteradas:** as outras 29. Todas trocaram o Fraunces pela Inter ajustada. Além disso:
- **Passo 1** (`AnotarValor`, `AnotarValorPagou`, `AnotarValorPaguei`, `PrimeiraAnotacao`, `AnotarErro`): botões de tipo, indicador de passos com nome, rótulo da pessoa que acompanha o tipo e "Continuar" no rodapé. `AnotarValorPaguei` mostra como ficariam **4 botões**, se "Eu paguei" for aprovado.
- **Passo 2** (`AnotarDescricao`, `AnotarDescricaoVazia`, `AnotarDescricaoMuitas`, `AnotarDescricaoBusca`, `AnotarDescricaoEditar`): estrela ao lado do campo e rótulo fixo.
- **Confira** (`AnotarResumo`, `AnotarResumoPagou`, `AnotarResumoPaguei`, `EditarRegistro`): cabeçalho novo; `AnotarResumo` ganhou a linha "Repetir".
- **Pessoa** (`Pessoa`, `PessoaNegativo`, `RegistroExcluido`, `PessoaEscuro`, `EditarPessoa`, `ExcluirPessoa`): histórico por mês, ícone de copiar ao lado do saldo, sem o botão "Receber pagamento", e dados de exemplo novos (3 meses da Ana Paula, com o mesmo saldo de R$ 95,00).
- **Só a fonte:** `Main`, `HomeConfirmado`, `HomeVazia`, `HomeErro`, `HomeEscuro`, `NovaPessoa`, `NovaPessoaErro`, `PessoaQuites`, `CoresComparacao`.

---

## Rodada 2: o que mudou e por quê (registro)

*Mantida para histórico. Três itens desta tabela foram substituídos na rodada 3: o botão "Trocar" e a folha `AnotarTipo` (viraram botões de tipo visíveis) e a fonte Fraunces (virou Inter).*

| # | Pedido do Jan | O que eu fiz |
|---|---|---|
| Uso real | "99% dos registros são débitos que as pessoas têm comigo; no fim do mês eles me pagam" | Virou a regra número um do desenho. **"Me deve" já vem marcado**, e o caso comum não tem escolha de tipo. Os tipos raros ficam atrás de um botão "Trocar". O pagamento do mês já abre com o saldo inteiro preenchido. |
| 1 | Vermelho no lugar do laranja? As cores parecem apagadas | Montei uma prancheta de comparação (`CoresComparacao`) com 3 opções medidas. **Recomendo a opção B, verde `#15803D` + vermelho `#D32F2F`**, já aplicada em todas as telas. O motivo do tom apagado está na seção 4.1. |
| 2 | Botão de adicionar pessoa no título "Pessoas", não no topo | Feito. O ícone de pessoa com "+" fica à direita do título "Pessoas", como no app atual. |
| 3 | Gostou do modo escuro | Mantido, com as cores novas recalculadas (seção 4.1). |
| 4 | Destaque no azul do app, `#2563EB` | Feito, com contraste conferido (seção 4.1). No modo escuro, `#2563EB` como texto dá 3,3:1 e reprova. Por isso, no escuro, texto e ícones de destaque usam `#93C5FD` (9,4:1). Os botões continuam `#2563EB` com texto branco (5,2:1). |
| 5 | Cartão principal pode virar carrossel; não entendeu o botão "Ana me pagou" | O cartão ficou **sem nenhum botão dentro** e com altura fixa, pronto para virar carrossel (seção 3.6). O atalho virou o botão **"Receber pagamento"**, fora do cartão, com verbo no rótulo e cara de botão. Ele fica longe do polegar de propósito, porque é uma ação mensal. |
| 6 | A descrição precisa dos favoritos ocupando a tela, e eles crescem | **A folha única saiu.** O registro voltou a ter passos, agora 3: Valor → Descrição → Confira. A tela de descrição abre **com o teclado fechado**, e as favoritas ocupam a tela em chips, as mais usadas primeiro. Com muitas, escrever filtra; para tirar uma, Editar → ✕. Há pranchetas com 0, 3 e 30 favoritas, busca e edição. |
| 7 | O resumo antes de salvar sumiu | **Voltou, redesenhado** (`AnotarResumo`). Num fluxo em passos ele vale o toque extra (justificativa na seção 3.4). |
| 8 | Gostou dos avatares com iniciais | Mantidos. |
| 9 | Gostou das setas ↗/↙ e do check | Mantidos. Agora aparecem também no seletor de tipo e no resumo. |

**Pranchetas removidas:** `Anotar`, `AnotarDevo`, `AnotarPagou`, `AnotarPaguei` (eram a folha única).
**Pranchetas novas:** `CoresComparacao`, `AnotarValor`, `AnotarDescricao`, `AnotarDescricaoVazia`, `AnotarDescricaoMuitas`, `AnotarDescricaoBusca`, `AnotarDescricaoEditar`, `AnotarResumo`, `AnotarValorPagou`, `AnotarResumoPagou`, `AnotarTipo`, `AnotarValorPaguei`, `AnotarResumoPaguei`.
**Pranchetas alteradas:** todas as outras. Mudaram as cores, o azul e o "+" de pessoa. Além disso, Pessoa e EditarRegistro mudaram de estrutura.

---

## Em uma frase

Hoje, anotar um "Me deve" com uma descrição favorita custa **6 toques e 4 telas** a partir da página da pessoa. A proposta faz o mesmo em **4 toques e 3 telas**, sem escolher tipo, com as favoritas ocupando a tela e com um resumo que mostra o saldo antes de salvar. Os saldos passam a ser frases: "Ana Paula te deve R$ 95,00", "Você deve para Marcos R$ 80,00".

As maiores mudanças:

1. **"Me deve" é o padrão.** Os tipos aparecem como 3 botões no passo 1, com "Me deve" marcado, o primeiro da esquerda. Trocar custa 1 toque.
2. **Três passos em vez de cinco.** Tipo, valor e pessoa → Descrição (favoritas em tela cheia) → Confira. A escolha de pessoa virou chips no passo 1, e a data foi para o resumo.
3. **Direção do dinheiro legível.** O saldo vira frase; verde quer dizer "a seu favor" e laranja "contra você"; cada movimentação leva sinal (+ ou −). A Home separa "Te devem" de "Você deve".
4. **Fechamento do mês sem digitar.** O ícone ao lado do saldo copia o valor para colar no WhatsApp. Para registrar o pagamento: Anotar → Me pagou → "Tudo: R$ 95,00" → Continuar → Anotar, com o último método (Pix) já marcado. Se a pessoa pagou outro valor, é só digitar: o campo começa vazio.
5. **Histórico que conta a história do mês.** Separadores por mês, cada um com o total anotado no mês.
6. **O que se repete, se anota uma vez.** Streaming, mensalidade ou compra parcelada no seu cartão: o app cria a anotação de cada mês sozinho, quando abre.
7. **Errar é barato.** O resumo mostra o saldo antes e depois. Desfazer aparece depois de salvar e de excluir. Tocar numa linha do histórico abre a edição.

---

## 1. Diagnóstico

### 1.1 O que já funciona (e fica)

- **Digitar o valor em centavos, da direita para a esquerda** (`05`, `06`). Quem digita 3-2-0-0 vê R$ 32,00, sem procurar a vírgula. Fica igual.
- **Separar o registro em passos por causa das favoritas.** Na rodada 1 eu não tinha entendido o motivo dos passos. Ele é bom: uma tela inteira para a descrição dá espaço a uma lista que cresce.
- **O total no topo da Home** (`20`). Fica, dividido em dois.
- **Descrições favoritas como chips** (`08`, `22`). *Chip* é o botão pequeno em forma de pílula (`ChoiceChip`/`ActionChip`). Ficam e ganham espaço.
- **Data padrão "hoje"** (`09`). O padrão está certo; só não precisa de uma tela inteira.
- **A revisão com frase** "Ana Paula tem este débito com você" (`11`). A ideia de resumir numa frase fica, com outro visual.
- **Snackbar depois de salvar** (`12`). *Snackbar* é a faixa escura temporária no rodapé. Fica, com um botão Desfazer.
- **Estados vazios explicativos** (`01`, `34`) e **confirmação antes de apagar uma pessoa** (`30`). Ficam.

### 1.2 O que não funciona, do maior impacto para o menor

Critérios: **velocidade** (toques e telas), **clareza** (entender sem pensar), **risco de erro** (anotar errado sem perceber) e **consistência** (a mesma coisa funcionar igual em todo lugar).

**1. O caso mais comum passa por telas que quase nunca mudam.** *(velocidade)*
Para um "Me deve" a partir da página da pessoa, hoje são: Débito → Valor → Descrição → **Data** → **Revisão** (`05`→`11`), 6 toques com uma favorita. A tela de data (`09`) existe para um campo que já vem certo, "hoje", na grande maioria das vezes. A partir da Home, ainda entra uma tela inteira só para escolher a pessoa (`04`).

**2. Não dá para ver quem deve a quem num relance.** *(clareza, risco de erro)*
- "Marcos -R$ 80,00" (`20`) tem a mesma cor dos saldos positivos.
- "Débito total: -R$ 80,00" (`33`) é uma dupla negação.
- No histórico (`23`), todos os valores aparecem sem sinal: um pagamento de R$ 30, que diminui a dívida, tem a mesma aparência de um gasto de R$ 45, que aumenta.
- "Total a receber R$ 1.215,00" (`32`) já desconta os R$ 80 que você deve ao Marcos. Na prática são R$ 1.295,00 a receber **e** R$ 80,00 a pagar.

**3. Linguagem contábil, e falta um caso.** *(clareza)*
"Qual o valor deste crédito que Marcos tem com você?" (`13`) precisa ser traduzido de cabeça. O "$" riscado quer dizer crédito, e o cartão de crédito quer dizer pagamento, embora os métodos sejam Dinheiro e Pix. E não existe "eu paguei de volta".

**4. A Home tem 15 botões com o mesmo peso.** *(clareza)*
Com 4 pessoas (`20`), são 3 ações rápidas e mais 3 ícones por linha, todos com o mesmo contorno azul e sem rótulo (#42). **Hierarquia visual** é a ordem em que o olho percorre a tela, definida por tamanho, cor e peso. Quando tudo pesa igual, nada se destaca.

**5. A pessoa precisa existir antes de anotar.** *(velocidade)*
No primeiro uso (`01`→`02`), é preciso cadastrar alguém antes de qualquer anotação. A tela de seleção (`04`, `15`) não oferece "adicionar": se a pessoa não existe, o usuário volta, cadastra e recomeça.

**6. Três padrões para a mesma tarefa.** *(consistência)*
Débito e crédito usam um passo por tela; pagamento usa um formulário único (`16`); a edição abre a revisão (`25`). Na revisão (`11`), os valores em azul parecem links, e os lápis repetidos poluem o card.

**7. Corrigir passa por um ⋮ de 24 px.** *(velocidade)*
O caminho é ⋮ → menu → revisão → lápis → campo → salvar (`24`→`26`). Além disso, "Remover débito" no menu (`24`) vira "Excluir o débito?" no diálogo (`27`).

**8. Botão desabilitado sem explicação, e teclado que não envia.** *(clareza)*
"Continuar" cinza (`05`) não diz o que falta. O ✓ do teclado só fecha o teclado (#43).

**9. Acabamento.** *(consistência)*
- Seletor de data em inglês (`10`), porque falta `flutter_localizations`.
- "Pagamento no Dinheiro" (`23`).
- Botão "Editar" para salvar o apelido (`29`).
- Maiúsculas variando entre telas.
- Placeholder "Descrição não informada" (`07`), que parece um aviso e não uma instrução.
- Cabeçalho de favoritos vazio (`07`).
- Datas repetidas no histórico, sem agrupar por dia.
- "Devedores" incluindo o Marcos, a quem você deve.

**10. Azul em tudo e sem modo escuro.** *(clareza)*
O azul aparece em ícones, contornos, valores e no logo, e por isso deixa de sinalizar "toque aqui".

---

## 2. Direção de design: "Caderneta de bolso"

**O conceito.** A caderneta do fiado da padaria tem uma página por cliente, uma linha por compra e o total escrito grande. É exatamente o uso do Jan: várias compras para a mesma pessoa ao longo do mês e, no fechamento, o total. A proposta pega a lógica e três pistas visuais, sem imitar papel:

- **Papel e tinta:** fundo off-white quente `#F6F4EF` (um branco levemente amarelado, que cansa menos que o branco puro) e texto quase preto `#1D1B18`.
- **Azul do app**, `#2563EB`, só no que é tocável ou está selecionado.
- **O número que importa em Inter grande:** o saldo, o total e o valor digitado usam a mesma Inter do resto, em peso 700 (um degrau acima dos títulos), maiores, com o desenho de tamanho grande da fonte e letras um pouco mais juntas. Uma fonte só no app inteiro. *(Na rodada 2 era o Fraunces, com serifa; saiu na rodada 3.)*

**Os princípios, revisados com o uso real:**

1. **O caso de 99% não tem escolha.** "Me deve", a pessoa da página em que você está, hoje e o último método de pagamento já vêm preenchidos. O usuário só digita o valor e escolhe a descrição.
2. **O polegar decide a posição.** Num estudo observacional de Steven Hoober (2013, 1.333 pessoas), 49% seguravam o celular com uma mão só. Para essa mão, o canto inferior direito é a área mais fácil. Por isso, nela ficam o botão "Anotar", o botão de tipo "Me pagou" (o tipo mais tocado, porque "Me deve" já vem marcado), o ✓ do teclado e o botão "Continuar" no rodapé. Ações raras podem ficar longe.
3. **Frase antes de número.** Todo saldo é uma frase, e um "-R$" nunca aparece sozinho.
4. **Cor com redundância.** Verde quer dizer a seu favor e laranja contra você (vermelho fica só para erro e excluir), sempre junto com uma palavra ou um sinal (seção 4.1).
5. **Errar é barato.** O resumo mostra o saldo antes e depois, o Desfazer aparece depois de salvar e excluir, e tocar numa linha abre a edição.

**Regras visuais:** cor de dinheiro só aparece em dinheiro; azul só no que reage ao toque; superfícies planas com fio de 1 px (*fio* é uma linha fina de borda) e sombra só no que flutua (o botão Anotar e o snackbar).

---

## 3. Novo fluxo e arquitetura de informação

**Arquitetura de informação** é o mapa de telas e de caminhos entre elas, como a tabela de rotas do `Navigator`, só que pensada do lado do usuário.

### 3.1 O mapa novo

```
Home  (resumo + Pessoas [+])
 ├─ [Anotar]  (canto inferior direito)
 │     → 1 Tipo, valor e pessoa → 2 Descrição (favoritas) → 3 Confira (+ Repetir) → Home + Desfazer
 ├─ [+] ao lado de "Pessoas"  → folha "Nova pessoa"
 └─ toque numa pessoa → Pessoa (saldo + histórico por mês)
       ├─ [Anotar]  (canto inferior direito)  → mesmo fluxo, pessoa já marcada
       │     (fechar o mês: Me pagou → "Tudo" → Continuar → Anotar)
       ├─ [ícone de copiar]  (ao lado do número do saldo)  → valor na área de transferência
       ├─ [Repetições]  (no título "Histórico")  → lista  → Editar repetição
       ├─ toque numa linha  → Confira em modo edição  → Salvar / Excluir + Desfazer
       └─ [lápis]  → folha "Editar pessoa"  → Excluir pessoa → diálogo
```

**Hoje** são 2 telas principais, mais 8 telas de fluxo (seleção ×2, valor, descrição, data, formulário de pagamento, revisão ×2), mais menus ⋮.
**Depois** são 2 telas principais, mais 3 passos, que são os mesmos para todos os tipos (pagamentos pulam a descrição), mais 2 telas de repetição, 3 folhas e 1 diálogo. Uma **folha** é um painel que sobe de baixo (`showModalBottomSheet`).

### 3.2 A linguagem (sem mudanças desde a rodada 1)

| Hoje no código | Na tela | Ajuda | Efeito em "quanto a pessoa te deve" | Frequência no uso do Jan |
|---|---|---|---|---|
| `OweType.debt` | **Me deve** | emprestei ou paguei algo | **+** verde | ~99%, padrão |
| `PaymentRecord` | **Me pagou** | recebi de volta | **−** neutro | ~1 por mês por pessoa |
| `OweType.credit` | **Eu devo** | pagou algo por mim | **−** laranja | raro |
| *não existe* | **Eu paguei** *(novo)* | devolvi o que eu devia | **+** neutro | raro |

Regras de texto:
- **Saldos usam palavras** ("te deve", "você deve", "quites"); **movimentações usam sinal** (+/−, com o "−" tipográfico U+2212).
- **Nada de artigo nem de pronome com gênero antes de nomes:** "para Marcos", "Ana me pagou", "Saldo inteiro". O app não sabe se é "o" ou "a", "ele" ou "ela".
- **"Devedor" vira "Pessoa"** e **"Registro" vira "Anotação"**.
- **Rótulo de ação começa com verbo:** "Anotar", "Continuar", "Excluir". "Ana me pagou" é uma afirmação; parece etiqueta de status, e foi por isso que pareceu um chip (ponto 5).

**"Eu paguei"** continua recomendado como `PaymentDirection { received, sent }` em `PaymentRecord` (seção 7). Para o Jan é raro, mas sem ele o histórico mente: chama de dívida algo que foi pagamento. Se for aprovado, ele entra como **4º botão de tipo, no fim, à direita** (seção 3.3).

### 3.3 O fluxo de registro em 3 passos (ponto 6)

O pedido do Jan: a descrição precisa de espaço amplo e crescente para as favoritas. A folha única da rodada 1 espremia as favoritas em duas linhas de chips, então ela saiu. O fluxo novo:

**Passo 1, "Tipo, valor e pessoa"** (`AnotarValor`). Lido de cima para baixo: o que foi, quanto, com quem.
- **Tipo: 3 botões lado a lado**, como os atalhos Pagamento · Crédito · Débito da Home atual (`20`), na ordem **Me deve · Eu devo · Me pagou**. "Me deve" vem marcado e fica **à esquerda**, onde a leitura começa. No app atual o Débito fica à direita porque precisa ser tocado; aqui ele já vem marcado e quase nunca é tocado. O tipo mais tocado passa a ser "Me pagou" (uma vez por mês por pessoa), que fica à direita, sob o polegar. O botão marcado tem borda azul de 2 px, fundo azul-claro, texto em negrito e um ✓ no canto (assim a seleção não depende só da cor). Cada botão tem 111 × 76 px. **Trocar de tipo custa 1 toque** (na rodada 2 eram 2: "Trocar" e depois o tipo). A folha `AnotarTipo` saiu.
- Tocar em "Me pagou" troca o passo na hora: **o valor fica vazio**, aparece ao lado dele o chip **"Tudo: R$ 95,00"** (o saldo da pessoa marcada) e o indicador passa a mostrar 2 passos (Valor · Confira), porque pagamento pula a descrição (`AnotarValorPagou`). Tocar no chip preenche o saldo inteiro; digitar outro valor desmarca o chip. Tocar em "Me deve" desfaz.
  - **Por que vazio:** entre avisar a pessoa e ela pagar, surgem contas novas, então o valor pago muitas vezes não é o saldo de hoje. Começar preenchido obrigaria a apagar antes de digitar; vazio, quem pagou tudo toca no chip e quem pagou outro valor só digita.
  - **Vindo da Home, sem pessoa escolhida** (`AnotarPagouSemPessoa`): o chip não aparece, porque ainda não há saldo para mostrar. No lugar, uma linha embaixo do valor avisa "Escolha quem te pagou: aparece o 'Tudo', que preenche o saldo inteiro". Ao escolher a pessoa, o chip surge ao lado do valor, na mesma linha, sem empurrar nada na tela. Considerei mostrar o chip desabilitado antes da escolha e descartei: um botão cinza sem valor não diz nada e parece quebrado.
  - **Outros casos:** se a pessoa escolhida está quites, ou se é você quem deve a ela, o "Tudo" do Me pagou não aparece (não há o que receber). Se a pessoa muda depois de tocar em "Tudo", o valor acompanha o saldo da nova pessoa; se o valor foi digitado, ele fica.
- **Valor**, grande, em Inter 48, peso 700. O teclado numérico abre sozinho.
- **A pessoa, com um rótulo que acompanha o tipo:** "Quem te deve?" (Me deve), "Para quem você deve?" (Eu devo), "Quem te pagou?" (Me pagou), "Para quem você pagou?" (Eu paguei). Embaixo, os chips de pessoa: a primeira é a última anotada e **já vem marcada**, como o "Me deve" (#88); vindo da página da pessoa, vem marcada ela. *(Na 2.0.0 os chips seguem a ordem da Home, a de cadastro.)*
  - **Por que uma pergunta que muda, e não um rótulo neutro** como "Pessoa" ou "Quem?": lida junto com o tipo marcado logo acima, a pergunta confirma a escolha ("Quem te deve? Ana Paula" é a frase "Ana Paula te deve"). Se o tipo estiver errado, a pergunta soa errada, e esse é justamente o erro mais perigoso do fluxo: anotar no sentido contrário. "Com quem?" não dizia quem deve a quem.
  - **Custo:** o rótulo muda quando o tipo muda. São sempre 13 a 21 caracteres numa linha só, então a tela não pula.
  - O erro, quando ninguém foi escolhido, é um só para os 4 tipos: "Escolha uma pessoa."
- **"Continuar" no rodapé** (ver "O rodapé e o teclado", abaixo). O ✓ do teclado faz o mesmo (#43).

**Se "Eu paguei" for aprovado:** entra um 4º botão, **no fim, à direita**: Me deve · Eu devo · Me pagou · Eu paguei. Confirmei a posição: os 3 de hoje não mudam de lugar, as duas dívidas ficam à esquerda e os dois pagamentos à direita, e os dois pagamentos, que são os tipos que de fato se tocam, ficam vizinhos e perto do polegar. Com 4, cada botão tem 82 px de largura (o mínimo de toque é 48) e o rótulo cai para 13 px. `AnotarValorPaguei` mostra esse caso. Considerei uma alternativa, trocar o rótulo "Me pagou" por "Eu paguei" quando você deve à pessoa marcada, e descartei: o botão mudaria de nome enquanto o usuário troca a pessoa nos chips logo abaixo.

**O indicador de passos: os 3 passos com nome** (opção A de `PassosComparacao`).
- **Como é:** no cabeçalho, embaixo do título "Nova anotação", uma linha com os 3 passos: **① Valor — ② Descrição — ③ Confira**. Cada passo tem um círculo de 20 px: o atual é azul cheio com o número em branco (5,2:1) e o nome em negrito; os feitos viram ✓ azul sobre azul-claro; os que faltam têm só o contorno e o número em cinza. Traços de 16 px ligam os círculos e ficam azuis até o passo atual.
- **Pagamento** mostra só 2: ① Valor — ② Confira.
- **O título não muda mais a cada passo:** é sempre "Nova anotação" (ou "Primeira anotação"). O nome do passo, inclusive o **"Confira"**, de que o Jan gostou, aparece no indicador, em destaque quando a pessoa chega nele.
- **Medidas:** cabe numa linha, com cerca de 300 dos 326 px livres no cabeçalho, e o cabeçalho continua com 64 px de altura.
- **Leitor de tela:** a lista se chama "Passo 1 de 3", e o passo atual é marcado como atual.
- **Por que A, e não as outras duas** da prancheta:
  - é a única que diz o nome dos passos: no Valor, já se vê que depois vêm Descrição e Confira;
  - B, um anel com "1/3", é compacto, mas um anel pequeno lembra o "carregando" e não diz o que vem depois;
  - C, uma linha fina e contínua, é a barra feita direito, mas é da mesma família da barra da rodada 2, que o Jan não gostou.

**O rodapé e o teclado.** Em todo passo, o botão principal (Continuar ou Anotar) fica num rodapé fixo: um fio de 1 px em cima, 16 px de folga em volta do botão e, embaixo, a área segura do sistema (cerca de 34 px no iPhone). É exatamente o `OweMeBottomActionArea` que já existe desde a #51 (`SafeArea` + 16 px). As telas estão desenhadas **com o teclado fechado**. Com ele aberto, o `Scaffold` empurra o corpo para cima e o sistema zera a área segura, então o botão fica **logo acima do teclado**, sem folga extra. Medindo no passo 1: 844 px de tela − 48 (topo) − 64 (cabeçalho) − 85 (rodapé) − cerca de 300 (teclado) deixam 347 px para o conteúdo, e tipo + valor + pessoa ocupam cerca de 330. Cabe sem rolar.

*Diferença de 4 px:* o widget usa 16 px dos lados, e as telas usam margem de 20. Nas pranchetas o botão segue os 20 px, alinhado com o conteúdo; no código, basta `EdgeInsets.fromLTRB(20, 16, 20, 16)`, ou deixar os 16 (diferença quase invisível).

**Passo 2, "Descrição"** (`AnotarDescricao`). Só existe para "Me deve" e "Eu devo".
- **Abre com o teclado fechado.** Num telefone de 844 px de altura, o teclado ocupa cerca de 300 px, 36% da tela. Fechado, ele deixa cerca de 410 px livres, o bastante para 8 linhas de chips, ou de 20 a 25 favoritas visíveis de uma vez. No app atual (`07`), o teclado abre sozinho e sobra espaço para cerca de 1 linha.
- **Chips em vez de lista:** nas 30 favoritas de exemplo cabem em média 2,7 chips por linha, contra 1 item por linha numa lista. Com a mesma altura, aparecem cerca de 3 vezes mais favoritas.
- **Tocar numa favorita preenche o campo e fica no passo**, com o cursor no fim e o teclado aberto, para completar ("Almoço" → "Almoço com a Ana"); "Continuar" avança (#88). *(Na rodada 3 o toque já avançava para o resumo; o Jan pediu a mudança depois de usar no iPhone.)*
- **Ordem: as mais usadas com esta pessoa, neste tipo, primeiro.** Em caso de empate, a mais recente. A contagem sai das próprias anotações, então não precisa de coluna nova no banco.
- **Busca:** o campo de descrição também filtra. Escrever "presente" deixa só "Presente da Bia" e "Vaquinha do presente" (`AnotarDescricaoBusca`). O filtro ignora maiúsculas e acentos ("acai" acha "Açaí"). Se o texto for igual a uma favorita, o chip dela aparece marcado (✓).
- **Um rótulo só no rodapé: "Continuar".** Com o campo vazio, segue sem descrição; com texto, usa o texto. Na rodada 2 o rótulo mudava para "Continuar com '…'" e quebrava com descrições longas (o campo aceita até 100 caracteres). Agora tem sempre 9 letras.
- **Como uma favorita nasce: pela estrela ao lado do campo**, como no app atual (`08`). Ela tem 3 estados: apagada (campo vazio, nada a favoritar), cinza e vazada (o texto ainda não é favorita) e azul e cheia (já é). Tocar na vazada salva, e um snackbar confirma com Desfazer (`AnotarDescricaoEstrela`). A estrela do resumo continua lá, para quem só decide no fim, e é a única na edição de uma anotação antiga.
- **Como sai:** tocar de novo na estrela cheia, ou "Editar" no cabeçalho, que deixa cada chip com um ✕ (`AnotarDescricaoEditar`). As duas formas têm Desfazer. As anotações antigas não mudam.
- **Com 0 favoritas** (`AnotarDescricaoVazia`), a área explica a estrela. **Com 3** (`AnotarDescricao`), há uma dica curta embaixo. **Com 30** (`AnotarDescricaoMuitas`), a área rola e a busca resolve.
- *Opcional, para quando a lista passar de ~40:* mostrar primeiro "usadas nos últimos 30 dias" e o resto recolhido em "Todas".

**Passo 3, "Confira"** (`AnotarResumo`). É o resumo redesenhado (ponto 7 da rodada 2, seção 3.4), agora com a linha "Repetir" (seção 3.7, C).

**Pagamentos pulam a descrição**, então são 2 passos: Valor → Confira.

### 3.4 O resumo volta (ponto 7)

Na rodada 1 eu tirei a revisão porque a folha única mostrava tudo numa tela só. **Num fluxo em passos isso deixa de ser verdade**: quando chega ao fim, o usuário já não vê o valor nem a pessoa. Um resumo volta a valer o toque, por 4 motivos:

1. **Mostra tudo junto uma vez**, antes de mexer no saldo de alguém.
2. **Abriga os campos que quase nunca mudam**: data (chips Hoje / Ontem / Outra data) e método (Pix | Dinheiro). Eles não ganham um passo próprio. Foi assim que o passo da data saiu.
3. **Mostra o efeito no saldo**: "Saldo com Ana Paula · Agora R$ 95,00 → Depois R$ 127,00". É a informação que a revisão atual não dá.
4. **É o mesmo lugar da edição.** Tocar numa linha do histórico abre o resumo em modo edição, como o app atual já faz (`25`). O modelo mental do Jan continua.

**Custo:** 1 toque a mais por anotação. Para quem anota 15 compras por mês para a mesma pessoa, são 15 toques extras no mês. Mesmo assim, o total fica 30 toques abaixo do app atual (seção 3.5).

**O que mudou no visual em relação a `11`, `14` e `19`:**
- Sai o card com 4 lápis e valores em azul.
- Entra um card com:
  - uma linha principal com avatar, nome e tipo (↗ Me deve), e o valor grande em verde;
  - linhas inteiras tocáveis (no mínimo 48 px) para alterar;
  - a estrela da favorita ao lado da descrição;
  - a data e o método já editáveis ali;
  - a linha "Repetir" (só em Me deve e Eu devo), que mostra "Não repete" até alguém mexer.
- Embaixo do card vem o painel "Agora → Depois", e no rodapé o botão "Anotar".

*Se no dia a dia o resumo começar a pesar,* há uma saída simples: tocar numa favorita salva direto, com Desfazer, e o resumo continua para quem toca em "Continuar". Fica como decisão futura (seção 8).

### 3.5 Antes e depois das tarefas principais

"Toque" conta só toques de navegação e escolha, sem a digitação. "Continuar" pode ser o ✓ do teclado.

#### Anotar um "Me deve" (Ana, Almoço, R$ 32, usando a favorita)

| | App atual | **Rodadas 2 e 3** |
|---|---|---|
| Da **página da Ana** | Débito → digita → Continuar → chip → Continuar → Continuar (data) → Confirmar: **6 toques, 4 telas** | **Anotar → digita → Continuar → Almoço → Anotar: 4 toques, 3 telas** |
| Da **Home** | Débito → Ana → digita → Continuar → chip → Continuar → Continuar → Confirmar: **7 toques, 5 telas** | **Anotar → Ana → digita → Continuar → Almoço → Anotar: 5 toques, 3 telas** |
| Pranchetas | `04`→`11` | `Pessoa`/`Main` → `AnotarValor` → `AnotarDescricao` → `AnotarResumo` → `HomeConfirmado` |

A rodada 3 não muda essa conta: "Me deve" já vem marcado, então os botões de tipo não custam toque no caso comum. **No mês do Jan**, com 15 compras para a mesma pessoa anotadas pela página dela: o app atual dá 6 × 15 = 90 toques; a proposta dá 4 × 15 = **60**.

#### Fechamento do mês (Ana paga os R$ 95 no Pix)

| | App atual | Rodada 2 | **Rodada 3** |
|---|---|---|---|
| **Avisar a Ana do total** (WhatsApp) | ler o número na tela e digitar no WhatsApp | igual | **Ana → ícone de copiar: 2 toques**, depois colar. Nada para redigitar, nada para errar. |
| Da **página da Ana**, pagou tudo | Pagamento → digita 9500 → dropdown → Pix → Continuar → Confirmar: **5 toques + digitação** | Receber pagamento → Continuar → Anotar: 3 toques, sem digitar | **Anotar → Me pagou → Tudo → Continuar → Anotar: 5 toques, sem digitar.** O Pix já vem marcado se foi o último método. |
| Da **Home**, pagou tudo | 6 toques + digitação | Anotar → Ana → Trocar → Me pagou → Continuar → Anotar: 6 toques, sem digitar | **Anotar → Me pagou → Ana → Tudo → Continuar → Anotar: 6 toques, sem digitar** |
| Da página da Ana, **pagou outro valor** (R$ 80, porque surgiu uma conta nova) | 5 toques + digitação | 3 toques + apagar o saldo + digitação | **Anotar → Me pagou → digita 8000 → Continuar → Anotar: 4 toques + digitação**, sem apagar nada |
| Pranchetas | `15`→`19` | — | `Pessoa` → `PessoaCopiado`; `Pessoa` → `AnotarValor` → `AnotarValorPagou` → `AnotarResumoPagou`; vindo da Home, `AnotarPagouSemPessoa` |

**O que custa tirar o atalho:** pagar tudo pela página da pessoa passou de 3 para 5 toques. Como acontece cerca de 1 vez por mês por pessoa, são 2 toques a mais por pessoa por mês. Em troca, a tela da pessoa fica só com o saldo, o histórico e o botão Anotar; o pagamento usa o mesmo caminho de qualquer anotação; e o pagamento parcial, que antes obrigava a apagar o saldo pré-preenchido, ficou com 1 toque a menos.

#### Ver quanto uma pessoa deve (sem mudanças desde a rodada 1)

| | App atual | Rodada 2 |
|---|---|---|
| Home | "Marcos -R$ 80,00", na mesma cor dos outros | "Marcos · você deve · R$ 80,00" em laranja: 0 toques, nada para interpretar |
| Página | "Débito total -R$ 80,00" e histórico sem sinal | "Você deve para Marcos R$ 80,00" e histórico com sinal, agrupado por dia |

#### Corrigir um valor (Cinema: era R$ 54, foi anotado R$ 45)

| | App atual | **Rodada 2** |
|---|---|---|
| Caminho | Ana → ⋮ (24 px) → Editar débito → lápis do valor → corrige → Salvar alterações | Ana → linha Cinema → no resumo, toca no valor → corrige → Continuar → Salvar alterações |
| Toques | 5 | 5 |
| Diferença | alvo de 24 px, nenhuma prévia | todos os alvos com 48 px ou mais; "Antes: R$ 45,00" e "Depois R$ 104,00" visíveis antes de salvar |
| Excluir | ⋮ → Remover → Excluir: 3 toques, sem volta | linha → Excluir: **2 toques, com Desfazer** |

Aqui a contagem empata. O ganho é de precisão e de segurança, não de velocidade.

#### Tipos raros (Eu devo, Eu paguei)

| | App atual | Rodada 2 | **Rodada 3** |
|---|---|---|---|
| Eu devo, a partir da página da pessoa | Crédito: o mesmo número de toques do débito | 2 toques a mais que o caso comum ("Trocar" e o tipo) | **1 toque a mais** (o botão "Eu devo") |

Pela página do Marcos, a quem você deve, o caminho também é o normal: Anotar e o tipo. Se "Eu paguei" for aprovado, ele tem o seu próprio "Tudo: R$ 80,00".

#### Favoritar uma descrição nova

| | App atual | Rodada 2 | **Rodada 3** |
|---|---|---|---|
| Onde | estrela ao lado do campo | só a estrela do resumo | **estrela ao lado do campo** (e, para quem decidir no fim, a do resumo) |
| Toques | 1 | 1, mas só no último passo | **1, no momento em que escreve** |

#### Anotar uma compra parcelada no seu cartão (Tio Carlos, geladeira em 10 × R$ 289,90)

| | Hoje (e na rodada 2) | **Rodada 3** |
|---|---|---|
| Caminho | anotar à mão todo mês, e lembrar de anotar | anotar uma vez; no Confira: Repetir → "por um número de meses" → − − (de 12 para 10) → Pronto |
| Toques | 4 × 10 = **40 toques, em 10 dias diferentes** | 4 + 5 = **9 toques, uma vez só** |
| Prancheta | — | `AnotarRepeticao` → `AnotarResumoRepete` |

### 3.6 O cartão de saldo (ponto 5)

**Pronto para virar carrossel.** O cartão da Home e o da Pessoa têm **altura fixa** (208 px na Home e 116 px na Pessoa). Dentro do cartão da Pessoa há um único elemento tocável: o ícone de copiar, que pertence à página do saldo (seção 3.7). Um carrossel futuro caberia assim:

```dart
SizedBox(
  height: 208,
  child: PageView(
    controller: PageController(viewportFraction: 0.92),
    children: [SaldoCard(...), GraficoCard(...)],
  ),
)
```

- Com `viewportFraction: 0.92`, uma borda do próximo cartão fica visível, e é isso que mostra que dá para arrastar.
- Pontinhos indicadores (8 px) aparecem embaixo só quando houver mais de uma página.
- **O ícone de copiar vai junto com a página do saldo:** ele copia o número ao lado dele, então faz sentido sumir quando outra página aparece. Arrastar para o lado em cima dele não copia nada por engano: no Flutter, um arrasto de mais de 18 px (`kTouchSlop`) cancela o toque. E, mesmo que copiasse, copiar não muda nenhum dado.
- Botões de ação maiores continuam fora do cartão.

**O botão "Ana me pagou" saiu do cartão.** O Jan achou que era um chip, e tinha razão de achar:
- era uma pílula clara dentro de um fundo tingido;
- tinha só 48 px de altura e nenhum outro botão perto;
- o rótulo era uma afirmação ("Ana me pagou"), não uma ação.

Além disso, ele otimizava a ação errada para quem anota 99% de "Me deve". A solução:
- **"Anotar" continua como botão flutuante no canto inferior direito**, igual na Home e na Pessoa. É o caso de 99%, na zona do polegar.
- **O pagamento passa pelo "Anotar":** na rodada 2 e no começo da rodada 3 havia um botão "Receber pagamento" abaixo do cartão. Na revisão, o Jan pediu para tirá-lo: o fechamento do mês usa o fluxo normal, com o tipo "Me pagou" e o chip "Tudo" (seção 3.3). A tela da pessoa fica com uma ação só, a mesma da Home.

### 3.7 As três funcionalidades novas (rodada 3)

#### A. Copiar o saldo (`Pessoa`, `PessoaCopiado`)

**Para quê:** no fim do mês, o Jan manda o total no WhatsApp ("Ana, deu R$ 95,00 este mês"). Hoje ele lê o número na tela e redigita.

**Onde fica: um ícone logo depois do número do saldo**, dentro do cartão (ideia do Jan). Os lugares considerados:

| Lugar | Por que sim | Por que não |
|---|---|---|
| **Ícone ao lado do número (aplicado)** | colado no que ele copia; discreto; vai junto com a página se o cartão virar carrossel | ocupa a largura de um ícone ao lado do número (cabe, ver abaixo) |
| Botão "Copiar" abaixo do cartão (1ª versão da rodada 3) | rótulo escrito | ocupava uma linha inteira da tela e dividia espaço com "Receber pagamento", que saiu |
| Ícone na barra do topo, ao lado do lápis | não ocupa espaço no cartão | um ícone sozinho no topo não diz *o que* copia; fica longe do número |

**Medidas do ícone:**
- desenho de 20 px, cinza (`tinta2`, 5,9:1 no fundo verde e 5,9:1 no laranja), dentro de uma **área de toque de 48 × 48 px**. Essa área avança 12 px sobre a margem interna do cartão, para não empurrar o número;
- **não compete com o número:** o número tem 52 px, peso 700 e cor; o ícone tem 20 px, traço fino e cinza;
- **cabe com saldos grandes:** "R$ 1.200,00" (Tio Carlos) mais o ícone usam cerca de 307 dos 322 px disponíveis. Acima disso, o número encolhe (`FittedBox`) e o ícone fica;
- quites: sem número, sem ícone.

**O que é copiado: "R$ 95,00"**, com o mesmo formato da tela.
- Com o "R$", porque o texto vai para uma conversa: quem lê "95,00" sozinho pode perguntar "95 o quê?". Apps de banco têm teclado próprio para o valor do Pix, então colar lá é raro, e quem colar apaga o "R$".
- Sem sinal e sem frase. O sentido (quem deve a quem) e o tom ficam na mensagem que o Jan escreve. Uma frase pronta ("Ana Paula, seu saldo comigo é…") imporia um tom.
- **Detalhe técnico conferido:** o `MoneyFormatter` do app usa `NumberFormat.simpleCurrency(locale: 'pt_BR')`, e o padrão de pt-BR do pacote `intl` (versão 0.20.2, a do projeto) põe um **espaço invisível especial** (U+00A0, "espaço que não quebra linha") entre "R$" e o número. Antes de copiar, trocar por um espaço comum: `texto.replaceAll('\u00A0', ' ')`. Alguns apps colam esse caractere de um jeito estranho.
- Saldo negativo (Marcos): copia "R$ 80,00", útil para pagar o valor certo.

**O retorno visual** (`PessoaCopiado`): o ícone vira um **✓ azul** por cerca de 2 segundos e volta a ser o ícone de copiar. Ao mesmo tempo, aparece embaixo o aviso curto **"Valor copiado"** (um snackbar sem botão, de 2 segundos). O leitor de tela lê "Valor copiado: R$ 95,00".
- **Detalhe para Android 13 ou mais novo:** nessas versões o próprio sistema mostra uma prévia do que foi copiado, no canto da tela, e a orientação do Android é o app não repetir o aviso. Recomendo mostrar o snackbar no iPhone e no Android 12 ou mais antigo, e no Android 13+ deixar só o ✓. A prancheta mostra o caso do iPhone.

**Complemento (sem desenho):** **tocar e segurar no próprio número** também copia, com o mesmo retorno. É o gesto que muita gente tenta primeiro num número; o ícone continua sendo o caminho visível.

#### B. Histórico por mês (`PessoaHistorico`, e todas as telas de pessoa)

**Para quê:** o ciclo do Jan é mensal (compras no mês, pagamento no fim). O histórico por dia da rodada 2 não mostrava esse ciclo. Nos 3 meses de exemplo da Ana Paula, 16 anotações em 16 dias diferentes dariam **16 cabeçalhos de dia**; por mês, ficam **3 cabeçalhos**.

**Como fica** (de cima para baixo, o mais recente primeiro):
- **Cabeçalho de mês:** "Dezembro", com "6 anotações" embaixo e, à direita, **"+R$ 95,00 · anotado no mês"**. Meses de outro ano levam o ano: "Dezembro de 2025".
- **"Anotado no mês"** = soma de "Me deve" menos soma de "Eu devo" daquele mês. Pagamentos ficam de fora da soma: eles aparecem como linhas e fecham o ciclo. Assim, o número responde "quanto a Ana pegou comigo em novembro?" (R$ 300,00), que é o que o Jan cobra.
- *Saíram na revisão do Jan:* uma faixa "Ficaram quites em …" dentro da lista, em cada fechamento, e a linha "em aberto desde 5 de dezembro" no cartão de saldo. As duas dependiam de achar a última vez em que o saldo zerou; ele achou que complicava a tela e a lógica.
- **Linhas:** o dia foi para o subtítulo ("Qua, 9 · Me deve"; "Hoje · Me deve"), já que o mês está no cabeçalho.
- **Meses antigos recolhidos:** o mês atual e o anterior aparecem abertos; os mais antigos viram uma linha só ("Outubro · 4 anotações · +R$ 180,00 ▾"), que abre com um toque. É opcional; sem isso, a lista só fica mais longa.

**De onde saem os números:** tudo é calculado na apresentação, a partir das anotações que já existem. Nada novo no banco.
- Agrupar por mês: `record.date.year` e `record.date.month`.
- No Flutter, a lista vira uma `sealed class HistoryItem` com 2 casos (cabeçalho de mês e anotação), desenhada por um `SliverList` com `switch`. Fixar o cabeçalho do mês no topo enquanto rola (`PinnedHeaderSliver`) é um extra opcional.

**Os dados de exemplo fecham:** em dezembro, 45 + 15 + 32 − 20 + 23 = R$ 95,00 em aberto, o saldo do cartão. Novembro somou R$ 300,00, pagos no Pix em 5 de dezembro. Outubro somou R$ 180,00, pagos em 3 de novembro.

#### C. Repetir todo mês (`AnotarRepeticao`, `AnotarResumoRepete`, `PessoaRepeticoes`, `EditarRepeticao`, `EditarOcorrencia`)

**Para quê:** algo que vale todo mês, como a parte da Ana no streaming (R$ 15,00, sem data para acabar) ou a geladeira que o Tio Carlos comprou no seu cartão em 10 parcelas de R$ 289,90. Só existe para **Me deve** e **Eu devo**; pagamento não se repete.

**Onde se configura:** no Confira, numa linha **"Repetir · Não repete ›"**. Tocar abre uma folha (`AnotarRepeticao`):
- título "Repetir todo dia 12" (o dia vem do "Quando");
- 3 opções de escolha única: **Não repetir** · **Todo mês, sem data para acabar** (ex.: streaming, mensalidade) · **Todo mês, por um número de meses** (ex.: compra parcelada no seu cartão);
- na terceira, um contador − / + (começa em 12) e a conta pronta: "Última: 12 de setembro de 2027 · total R$ 2.899,00";
- botão "Pronto".

De volta ao Confira (`AnotarResumoRepete`), a linha mostra "Todo dia 12 · por 10 meses", e o painel de saldo ganha uma nota: "Depois, mais R$ 289,90 todo dia 12, até 12 de setembro de 2027 (10 de 10)". A anotação de hoje é a 1ª das 10.

**No histórico:** cada anotação criada pela repetição leva um ícone ↻ no subtítulo, com "todo mês" ou "2 de 2". Fora isso, é uma linha como as outras, porque **é** uma anotação como as outras.

**Onde ver, editar e encerrar:** no título "Histórico" da pessoa, o botão **"↻ Repetições"** abre a lista (`PessoaRepeticoes`):
- **Ativas:** "Streaming · +R$ 15,00 · Todo dia 10, sem data para acabar · Próxima: 10 de janeiro · 3 anotadas".
- **Encerradas:** "Ingresso do show · Todo dia 15 · 2 de 2 · Terminou em 15 de novembro".
- Tocar numa ativa abre **"Editar repetição"** (`EditarRepeticao`): valor, descrição, dia do mês e "até quando", com o aviso "Vale a partir da próxima, em 10 de janeiro. As 3 já anotadas continuam com R$ 15,00". No rodapé, "Encerrar" e "Salvar".

**Editar uma vs. editar a série: duas portas, sem a pergunta "só esta ou todas?".**
- **Tocar numa anotação repetida no histórico** abre a edição normal (`EditarOcorrencia`), com um aviso em cima: "Esta anotação veio da repetição Streaming (todo dia 10). Mudar aqui vale só para ela", e o link "Editar a repetição".
- **Editar a repetição** muda só os meses que ainda não foram criados.
- **Por que nunca mudar as passadas:** o Jan fecha as contas todo mês. Se subir o streaming de R$ 15 para R$ 18 mudasse outubro e novembro, que já foram pagos, o saldo ficaria "devendo" R$ 6 sem ninguém ter comprado nada. Com as duas portas separadas, cada tela tem um significado só, e o app não precisa da pergunta "só esta / esta e as próximas / todas" que os calendários fazem.

**Regras e casos de borda** (detalhe de domínio na seção 7.3):
- **Quando as anotações nascem:** sem servidor e sem notificação, então o app cria as que venceram **quando abre** (e quando volta do segundo plano). Ficou 3 meses sem abrir: cria as 3 de uma vez e avisa num snackbar ("3 anotações repetidas foram criadas").
- **Dia 31:** nos meses mais curtos, cai no último dia (28 ou 29 de fevereiro, 30 de abril) e volta ao 31 em março. A conta parte sempre do dia escolhido, nunca da data do mês anterior; senão, depois de fevereiro, a repetição ficaria no dia 28 para sempre. A folha avisa quando o dia escolhido é 29, 30 ou 31: "Nos meses sem dia 31, entra no último dia do mês".
- **Data de início no passado** ("Outra data" = 10 de outubro): ao salvar, cria logo as que já venceram (outubro, novembro e dezembro), e o painel do Confira avisa "Vai criar 3 anotações agora". Data no futuro não existe: o seletor de data já bloqueia.
- **Excluir uma anotação repetida:** some só ela, e não volta na próxima abertura.
- **Encerrar:** para de criar; as já criadas ficam. A repetição vai para "Encerradas".
- **Excluir a pessoa:** apaga as repetições junto (o diálogo de `ExcluirPessoa` diz "as 2 repetições").
- **Repetição só nasce ao anotar.** Transformar uma anotação antiga em repetição ficou de fora (seção 8).

---

## 4. Sistema visual

Um **token** é um nome para um valor de design, como uma constante em `OweMeColors`. O código usa o nome, não o hex, e o tema escuro troca só os valores.

### 4.1 Cores

#### A decisão: laranja para "contra você", vermelho só para erro e excluir (rodada 3)

O Jan escolheu **C, verde + laranja vivo**, com os mesmos valores de `CoresComparacao`. A prancheta tem agora o título "Cor: decidido verde + laranja vivo (C)", e a opção C, a etiqueta "Escolhida e aplicada".

| "Contra você" (`contra`) | Claro: **`#C2410C`** | Escuro: **`#FB923C`** |
|---|---|---|
| Texto na superfície (branco / cinza-escuro) | **5,2:1** | **7,5:1** |
| Texto no papel (creme / quase-preto) | **4,7:1** | **8,2:1** |
| Número grande no fundo do cartão (`contraFundo` `#FFF1E8` / `#3A2416`) | 4,7:1 | 6,4:1 |
| Ícone ↙ no fundo azul do botão de tipo marcado | 4,8:1 | 6,3:1 |

Todos os fundos onde há texto laranja passam do mínimo de 4,5:1, então **o tom não precisou de ajuste**. Um fundo reprova: `superficie2` (o bege dos avatares e do cartão de quites), com 4,4:1 no claro. Hoje nenhum texto laranja fica sobre ele, e a regra é que nunca fique.

**Erro e excluir continuam vermelhos** (`perigo`: `#D32F2F`; no escuro, `#F87171`), separados do laranja:
- **O motivo é o pedido do Jan:** "você deve para Marcos" não pode ser lido como erro. Com uma cor só para as duas coisas, isso seria inevitável. Com duas, cada uma tem um sentido: **laranja é uma situação normal** (você deve dinheiro a um amigo) e **vermelho é algo errado ou que apaga** (valor inválido, "Excluir").
- **Se erro passasse a usar o laranja,** uma mensagem de erro ficaria com a cara de "dívida", e o laranja ganharia o tom de alarme que a troca queria tirar.
- **As duas cores ficam a 17 graus de matiz uma da outra no claro** (laranja 17°, vermelho 0°) e a 27 no escuro. Para quem tem deuteranopia, elas ficam parecidas. Por isso o erro vem sempre com o ícone de alerta e um texto, e excluir sempre com o ícone de lixeira e a palavra "Excluir": a cor nunca carrega o sentido sozinha.
- **Onde o vermelho aparece agora:** só em 9 pranchetas, todas de erro ou exclusão (`AnotarErro`, `NovaPessoaErro`, `HomeErro`, `EditarRegistro`, `EditarOcorrencia`, `EditarRepeticao`, `EditarPessoa`, `ExcluirPessoa`, `AnotarDescricaoEditar`). A página do Marcos não tem vermelho.
- **Custo:** a ideia da rodada 2 de "um vermelho só no app todo" se perde; passam a existir dois tons quentes. No uso do Jan isso pesa pouco: o laranja só aparece quando ele deve a alguém, e o vermelho, quando algo dá errado ou ele apaga algo.

#### A pergunta do vermelho (ponto 1 da rodada 2, mantida como registro)

**Por que as cores pareciam apagadas.** Texto pequeno precisa de contraste de pelo menos **4,5:1** com o fundo (norma WCAG de acessibilidade; 1:1 é invisível e 21:1 é preto no branco). Para passar disso sobre o branco, uma cor precisa ser escura. Na rodada 1 eu fui além do necessário e puxei para tons terrosos, por causa da ideia de caderneta: verde `#0B6B45` (6,6:1) e terracota `#A8430C` (6,0:1). Cores mais escuras que o necessário parecem "sujas". Não era uma regra; era uma escolha de estilo com folga de contraste.

A prancheta **`CoresComparacao`** mostra 3 opções lado a lado, nos modos claro e escuro, com os números medidos:

| | A · atual | **B · verde + vermelho** | C · verde + laranja vivo |
|---|---|---|---|
| Cores (claro) | `#0B6B45` + `#A8430C` | **`#15803D` + `#D32F2F`** | `#15803D` + `#C2410C` |
| Texto pequeno sobre branco | 6,6:1 e 6,0:1 | **5,0:1 e 5,0:1** | 5,0:1 e 5,2:1 |
| Texto pequeno sobre o fundo papel | 6,0:1 e 5,5:1 | 4,6:1 e 4,5:1 | 4,6:1 e 4,7:1 |
| Número grande no fundo tingido (mínimo 3:1) | 5,7:1 e 5,2:1 | 4,5:1 e 4,4:1 | 4,5:1 e 4,7:1 |
| Cores (escuro) | `#5BD09A` + `#FF9F70` | `#6BCB8B` + `#F87171` | `#6BCB8B` + `#FB923C` |
| Texto sobre superfície escura | 8,8:1 e 8,4:1 | 8,5:1 e 6,1:1 | 8,5:1 e 7,5:1 |
| Com deuteranopia: diferença de claridade entre as duas cores | 1,3:1 | 1,3:1 | 1,2:1 |

**O que os números dizem:**
- **Mais vivo dentro da regra é possível.** B e C usam cores mais puras, paradas perto do mínimo seguro (5:1), e por isso parecem mais vivas sem perder legibilidade.
- **Alguns tons que parecem óbvios reprovam como texto.** O laranja vivo `#EA580C` dá 3,6:1, e o verde atual do app, `#16A34A`, dá 3,3:1. Os dois servem para áreas grandes, mas não para os valores das linhas.
- **Daltonismo:** cerca de 8% dos homens e 0,5% das mulheres têm daltonismo vermelho-verde. Para eles, as três opções se parecem: as duas cores viram tons de oliva e de mostarda com quase a mesma claridade (1,2:1 a 1,3:1). Nenhum par resolve isso só com cor, nem o vermelho nem o laranja. Quem resolve é a regra que já existe: palavra ("te deve" / "você deve") e sinal (+/−) sempre junto da cor. Nesse quesito, o vermelho não é pior que o laranja.

**Os trade-offs do vermelho:**
- **A favor:** "ficar no vermelho" já quer dizer dever dinheiro em português, então o significado é imediato. A cor é mais viva com o mesmo contraste. E o app passa a ter **um vermelho só**, para dinheiro contra você, erro e excluir.
- **Contra:** vermelho também é a cor de erro. Uma situação normal, como dever R$ 80 a um amigo, empresta a linguagem de alarme. A mitigação é dupla: o vermelho aparece só nos números e no fundo bem claro do cartão, nunca em botões ou blocos grandes; e erro e excluir vêm sempre com ícone (⚠ ou lixeira) e texto.
- **No uso do Jan, o custo é pequeno:** como 99% das anotações são "Me deve", as telas dele são quase sempre verdes. O vermelho só aparece quando ele deve a alguém.

**Saturar mais as duas cores:**
- O que cansa a vista numa tela de uso diário são **áreas grandes de cor forte**, não números coloridos. Na página da Ana, as caixas de todos os números coloridos somam cerca de 6% da área da tela, e a tinta das letras em si é uma fração disso; já o fundo tingido do cartão ocupa cerca de 12% (350 × 116 px numa tela de 390 × 844). Por isso o texto pode ser vivo, e os fundos tingidos ficam bem claros, com luminosidade em torno de 95%.
- No modo escuro, cores muito saturadas sobre quase-preto parecem "vibrar". Por isso o escuro usa versões mais claras e um pouco menos saturadas (`#6BCB8B` em vez do neon `#4ADE80`), ainda com 8,5:1.

**Minha recomendação na rodada 2 foi B, verde `#15803D` + vermelho `#D32F2F`.** Na rodada 3 o Jan escolheu C (ver acima); os dois itens abaixo explicam o tom do vermelho, que continua em erro e excluir.
- O vermelho fica um tom abaixo do `#DC2626` atual do app. O motivo é que `#DC2626` dá 4,4:1 sobre o fundo papel e reprova; `#D32F2F` dá 4,5:1 e passa.
- A margem sobre o mínimo é pequena (4,5:1 a 4,6:1 no fundo papel). Por isso, valores em verde e vermelho ficam sempre sobre a superfície branca, onde dão 5,0:1.

#### Destaque azul (ponto 4)

| Uso | Claro | Escuro | Contraste |
|---|---|---|---|
| Botão principal e botão Anotar (fundo) | `#2563EB` | `#2563EB` | texto branco 5,2:1 nos dois modos; no escuro, a borda do botão contra o fundo dá 3,6:1 (mínimo 3:1 para formas) |
| Botão pressionado | `#1D4ED8` | `#1D4ED8` | texto branco 6,7:1 |
| Texto, ícone e borda de seleção | `#2563EB` | **`#93C5FD`** | claro: 5,2:1 no branco, 4,7:1 no papel. Escuro: `#2563EB` daria **3,3:1 (reprova)**, `#93C5FD` dá 9,4:1 |
| Fundo de item selecionado | `#EFF6FF` | `#1B2A47` | texto de destaque sobre ele: 4,7:1 (claro) e 7,9:1 (escuro) |
| Ação do snackbar | `#93C5FD` sobre `#2B2925` | `#1D4ED8` sobre `#F3F0EA` | 8,1:1 e 5,9:1 |

O fundo de seleção do escuro, `#1B2A47`, não está na escala do Jan. Ele foi derivado do azul, porque `#EFF6FF` sobre um fundo escuro ofuscaria.

#### Tabela completa de tokens (rodada 3)

Pedido do Jan na rodada 3: todos os tokens, um por linha, nos dois modos. A rodada 3 **não criou cor nova**: botões de tipo, indicador de passos, estrela, Copiar e repetição reusam os tokens abaixo. Os nomes estão em português, como sugestão para `OweMeColors`. O contraste foi medido com a fórmula da WCAG; "papel" é o fundo da tela e "superfície" é o branco dos cards. Os tokens de tipografia (todos em Inter) estão na seção 4.2.

| Token | Claro | Escuro | Para que serve | Contraste medido (claro / escuro) |
|---|---|---|---|---|
| `papel` | `#F6F4EF` | `#141312` | Fundo das telas | — |
| `superficie` | `#FFFFFF` | `#1E1C1A` | Cards, listas, folhas, rodapé dos passos | — |
| `superficie2` | `#EFECE5` | `#2A2724` | Avatares, cartão de quites, ícone dos pagamentos | `tinta2` sobre ela: 5,5:1 / 6,2:1 |
| `fio` | `#E3DFD6` | `#36322E` | Divisórias e borda dos cards (decorativo) | — |
| `contorno` | `#8C867C` | `#7D776E` | Borda de campos, de botões de contorno e dos − / + | 3,6:1 / 3,8:1 na superfície; 3,3:1 / 4,2:1 no papel (mínimo para formas: 3:1) |
| `contornoSuave` | `#CBC5BA` | `#4A4540` | Borda de chips e de botões de tipo não marcados; estrela apagada | 1,7:1 / 1,8:1: decorativo, porque o texto identifica o controle |
| `tinta` | `#1D1B18` | `#F3F0EA` | Texto principal | 15,6:1 / 16,3:1 no papel |
| `tinta2` | `#625D55` | `#ADA79D` | Texto secundário, ícones neutros | 5,9:1 / 7,8:1 no papel; 5,9:1 / 5,9:1 no fundo verde; 5,9:1 / 6,1:1 no fundo laranja |
| `placeholder` | `#625D55` | `#ADA79D` | Texto de exemplo nos campos vazios | 6,5:1 / 7,1:1 na superfície |
| `acento` | `#2563EB` | `#2563EB` | Fundo do botão principal e do botão Anotar | — |
| `noAcento` | `#FFFFFF` | `#FFFFFF` | Texto sobre `acento` | 5,2:1 / 5,2:1 |
| `acentoPressionado` | `#1D4ED8` | `#1D4ED8` | Botão principal pressionado | texto branco 6,7:1 |
| `acentoTexto` | `#2563EB` | `#93C5FD` | Texto, ícone e borda de seleção (botão de tipo marcado, estrela cheia, "Copiado") | 5,2:1 / 9,4:1 na superfície; 4,7:1 / 10,3:1 no papel |
| `acentoFundo` | `#EFF6FF` | `#1B2A47` | Fundo do que está selecionado; caixa de aviso | `tinta` sobre ele: 15,8:1 / 12,6:1; `tinta2`: 6,0:1 / 6,0:1 |
| `aFavor` | `#15803D` | `#6BCB8B` | Dinheiro a seu favor; ícone ↗ | 5,0:1 / 8,5:1 na superfície; 4,6:1 / 9,3:1 no papel; 4,6:1 / 7,2:1 no botão de tipo marcado |
| `aFavorFundo` | `#EAF6EE` | `#17301F` | Fundo do cartão "te deve", círculo do ícone ↗ | número grande sobre ele: 4,5:1 / 7,1:1 (mínimo para texto grande: 3:1) |
| `contra` | `#C2410C` | `#FB923C` | Dinheiro contra você (laranja vivo, opção C); ícone ↙ | 5,2:1 / 7,5:1 na superfície; 4,7:1 / 8,2:1 no papel; **nunca sobre `superficie2`** (4,4:1 no claro) |
| `contraFundo` | `#FFF1E8` | `#3A2416` | Fundo do cartão "você deve", círculo do ícone ↙ | número grande sobre ele: 4,7:1 / 6,4:1 |
| `perigo` | `#D32F2F` | `#F87171` | Erro de validação e excluir, **separado de `contra`** | 5,0:1 / 6,1:1 na superfície; 4,5:1 / 6,7:1 no papel |
| `perigoFundo` | `#FCEDED` | `#3A1C1C` | Círculo do ícone de erro e do diálogo de excluir | — |
| `noPerigo` | `#FFFFFF` | `#2A0A0A` | Texto do botão "Excluir" | 5,0:1 / 6,6:1 |
| `snackbar` | `#2B2925` | `#F3F0EA` | Fundo da faixa de aviso | — |
| `snackbarTexto` | `#F3F0EA` | `#1D1B18` | Texto da faixa | 12,8:1 / 15,1:1 |
| `snackbarAcao` | `#93C5FD` | `#1D4ED8` | "Desfazer" | 8,1:1 / 5,9:1 |
| `veu` | `rgba(20,19,18,0.48)` | `rgba(0,0,0,0.60)` | Escurece a tela atrás de folhas e diálogos | — |
| `alca` | `#CFC9BE` | `#4A4540` | A "alça" de 32 × 4 px no topo das folhas (decorativo) | — |
| `sombraAnotar` | `0 6px 18px rgba(37,99,235,0.32)` | `0 6px 18px rgba(0,0,0,0.50)` | Sombra do botão Anotar | — |

No cartão da Pessoa, a frase ("Ana Paula te deve") usa `tinta` (15:1) e não a cor do saldo. Só o número grande é colorido, e ele é texto grande, para o qual 3:1 basta.

### 4.2 Tipografia

#### A fonte dos números (ponto 1 da rodada 3): decidido Inter

O Fraunces saiu: o Jan achou estranho, e a serifa ("pezinhos" nas pontas das letras) destoava da Inter do resto do app. A prancheta **`FontesComparacao`** comparou 3 candidatas sem serifa, aplicadas à marca, ao cartão da Home ("Te devem R$ 1.295,00") e ao da Pessoa ("Ana Paula te deve R$ 95,00"), nos modos claro e escuro, mais os algarismos de 0 a 9:

| | **A · Inter (escolhida)** | B · Manrope | C · Space Grotesk |
|---|---|---|---|
| O que é | a mesma fonte do resto do app | geométrica, de formas redondas e abertas | derivada de uma fonte de programação (Space Mono) |
| Arquivos de fonte a mais no app | 0 | 1 | 1 |
| No cartão | sem ajuste, o número tem a mesma cara do texto; **com o ajuste abaixo, ele lidera** | o número ganha voz própria, sem parecer estranho | muita personalidade; chama atenção para a própria fonte |

Eu tinha recomendado B; **o Jan escolheu A**, e o app fica com uma fonte só. A prancheta continua no canvas, com o título "Fonte: decidido Inter (A)", e a coluna A mostra a Inter exatamente como ficou nas telas.

**O ajuste que devolve o destaque ao número, dentro da própria Inter:**

| Recurso | Manrope (comparação) | Inter, 1ª versão | Inter, 2ª versão | **Inter, decidido** | Por quê |
|---|---|---|---|---|---|
| Peso | 700 | 800 | 600 | **700** | 800 ficou pesado demais e 600, leve demais. Com 700, o número fica um degrau acima dos títulos (600) |
| Tamanho | saldo 48, total e valor 44 | 52 / 48 | 52 / 48 | **saldo 52, total e valor 48** | o saldo de 52 px é 3,5 vezes a frase de 15 px acima dele |
| Desenho de tamanho grande | — | `opsz` 32 | `opsz` 32 | **eixo `opsz` em 32** | a Inter tem um eixo de "tamanho óptico" (de 14 a 32): em 32 ela usa o desenho próprio para títulos, mais fechado e firme |
| Espaçamento entre letras | −0,5 px | −0,03 em | −0,02 em | **−0,025 em** (−1,3 px no saldo, −1,2 px no total) | quanto mais grosso o traço, mais a letra grande pode se aproximar sem embolar; 700 fica no meio do caminho |
| Algarismos | proporcionais | tabulares | tabulares | **tabulares** (todos com a mesma largura) | o valor digitado não "dança" enquanto cresce, e os números dos cartões alinham com os das listas |
| "R$" | 58%, mesmo peso | 55%, peso 600 | 50%, peso 500 | **50% do tamanho, peso 500** | dois degraus abaixo dos dígitos, que lideram; com 700 no número, não precisou mudar |

**A marca "OweMe" fica em 700, igual aos números** (Inter, 26 px, −0,5 px). Considerei subir para 800 para ela continuar "acima" dos números e descartei:
- a hierarquia entre marca e número já vem do tamanho e do lugar: a marca tem 26 px e fica sozinha no topo da Home; o número tem 48 a 52 px e fica no cartão;
- 800 é justamente o peso que o Jan achou pesado demais;
- com 700, o app fica com uma regra simples de peso: 400 a 600 para texto e títulos, 700 para destaque (números grandes e marca).

A prancheta `FontesComparacao` tem uma faixa com o mesmo total ("Te devem R$ 1.295,00", 48 px) nos pesos 500, 600, 700 e 800, nos modos claro e escuro, com o 700 marcado como aplicado, e o título "Fonte: decidido Inter (A), peso 700". Trocar de peso é mudar uma constante.

#### Tokens de tipografia

| Token | Fonte | Tamanho / altura de linha | Peso | Espaçamento | Extras | Onde |
|---|---|---|---|---|---|---|
| `numeroSaldo` | Inter | 52 / 56 | 700 | −0,025 em | `opsz` 32, tabulares; "R$" 26 px peso 500 | cartão da Pessoa |
| `numeroTotal` | Inter | 48 / 52 | 700 | −0,025 em | `opsz` 32, tabulares; "R$" 24 px peso 500 | cartão da Home, valor do Confira, valor sendo digitado |
| `marca` | Inter | 26 / 32 | 700 | −0,5 px | — | "OweMe" no topo da Home |
| `tituloTela` | Inter | 20 / 28 | 600 | 0 | — | título de tela e de passo |
| `tituloSecao` | Inter | 17 / 24 | 600 | 0 | — | "Pessoas", "Histórico", nome do mês |
| `corpo` | Inter | 16 / 22 | 500 · 600 | 0 | tabulares nos valores | nomes, valores de linha, campos |
| `rotulo` | Inter | 14 / 20 (13 com 4 botões de tipo) | 500 · 600 | 0 | — | rótulos de campo, chips, botões de tipo |
| `secundario` | Inter | 13 / 18 | 400 | 0 | — | subtítulos, indicador de passo |
| `legenda` | Inter | 12 / 16 | 400 | 0 | — | contadores, notas pequenas |

Valores em lista usam **algarismos tabulares** (todos os dígitos com a mesma largura): `FontFeature.tabularFigures()`. O menor texto do app tem 12 px.

### 4.3 Espaçamento, raios e elevação

- Espaçamento em base 4: 4, 8, 12, 16, 20, 24, 32. Isso reaproveita o `OweMeSpacing`, hoje com `//TODO use this?`. Margem lateral de 20 px.
- **Alvos de toque de pelo menos 48 px.** Chips têm 44 px visíveis, e o `materialTapTargetSize.padded` do Flutter completa os 48. O ✕ dos chips em edição tem 44 × 44.
- **Raios** (arredondamento dos cantos):

  | Elemento | Raio |
  |---|---|
  | Campos | 12 |
  | Listas, botões de tipo, caixa de aviso | 16 |
  | Botão flutuante Anotar | 18 |
  | Cartões de saldo e resumo | 20 |
  | Folhas e diálogos | 28 |
  | Chips, botões e avatares | pílula |

- **Sombra** só no botão Anotar e no snackbar.
- **Rodapé dos passos:** fio de 1 px em cima, 16 px em volta do botão de 52 px e a área segura embaixo: 119 px com o teclado fechado e 85 px com ele aberto.

### 4.4 Componentes-chave

- **Cartão de saldo.** Home: "Te devem" com o número grande em verde, e embaixo "Você deve" com o valor em laranja. Pessoa: fundo tingido, a frase em tinta e o número em Inter 52, peso 700. Altura fixa (208 e 116 px) e nada tocável dentro (pronto para carrossel). Quites: "Você e Bia estão / Quites", em fundo neutro.
- **Ícone de copiar:** dentro do cartão da Pessoa, logo depois do número: desenho de 20 px em `tinta2`, área de toque de 48 × 48 px. Ao tocar, vira ✓ em `acentoTexto` por cerca de 2 s, com o snackbar "Valor copiado". Não aparece quando estão quites.
- **Chip "Tudo: R$ X":** ao lado do valor nos tipos de pagamento, com o saldo da pessoa escolhida. Desmarcado no começo (o valor começa vazio); tocar preenche o saldo inteiro. Some enquanto não há pessoa escolhida ou quando não há saldo a quitar naquele sentido.
- **Linha de pessoa:** avatar com iniciais, nome, estado ("te deve" / "você deve" / "quites") e o valor colorido, **sem sinal**.
- **Cabeçalho de mês:** nome do mês e número de anotações à esquerda; "+R$ 95,00 · anotado no mês" à direita. Mês antigo recolhido: o mesmo, num card tocável de 72 px com ▾.
- **Linha de anotação:** ícone do tipo (↗ verde, ↙ laranja, ✓ neutro), título, dia e tipo ou método ("Qua, 9 · Me deve"), e o valor **com sinal**. Se veio de uma repetição, ↻ e "todo mês" ou "2 de 2".
- **Botões de tipo:** 3 (ou 4) botões iguais, lado a lado, na ordem Me deve · Eu devo · Me pagou (· Eu paguei), com ícone em cima e rótulo embaixo, 76 px de altura. O marcado tem borda azul de 2 px, fundo `acentoFundo`, rótulo em negrito e um ✓ no canto. Semântica de escolha única (como `Radio`).
- **Indicador de passos:** os passos com nome (① Valor — ② Descrição — ③ Confira) embaixo do título "Nova anotação". Círculos de 20 px: atual azul cheio, feito com ✓ sobre azul-claro, a seguir só com contorno; traços de 16 px entre eles. Pagamentos mostram 2 passos.
- **Rótulo da pessoa:** uma pergunta que acompanha o tipo marcado ("Quem te deve?", "Para quem você deve?", "Quem te pagou?", "Para quem você pagou?").
- **Campo de valor:** "R$" menor e mais leve, e o número em Inter 48, peso 700, com algarismos tabulares, com sublinhado azul quando ativo e vermelho (`perigo`) quando há erro. No pagamento, chip "Tudo: R$ 95,00" ao lado.
- **Campo de descrição com estrela:** lupa à esquerda, estrela de 48 × 48 px à direita, fora do campo, com 3 estados (apagada, vazada, cheia).
- **Chips de favorita:** estrela pequena e texto, quebrando em várias linhas e ocupando a tela. Marcado (✓) quando o texto do campo é igual. Em edição, um ✕ vermelho no fim de cada chip.
- **Resumo:** card com linhas tocáveis (pessoa e valor, descrição, quando, repetir) e o painel "Agora → Depois", que ganha uma nota ↻ quando há repetição.
- **Folha "Repetir":** 3 opções de escolha única em linhas de 60 px, contador − / + de 48 px e a conta da última data e do total.
- **Caixa de aviso:** fundo `acentoFundo`, ícone azul, texto e, se preciso, um link ("Editar a repetição").
- **Ação principal:** o botão flutuante "Anotar", de 56 px, no canto inferior direito, na Home e na Pessoa. Nos passos, o botão "Continuar" ou "Anotar", de 52 px e largura total, no rodapé (seção 4.3).
- **Snackbar com Desfazer.**
- **Ícones** (`Icons.*`): `north_east`, `south_west`, `check_circle_outline`, `edit`, `person_add_alt`, `close`, `search`, `star`/`star_border`, `calendar_today`, `delete_outline`, `error_outline`, `refresh`, `menu_book`, `chevron_right`, `expand_more`, e na rodada 3 `content_copy`, `check`, `repeat`, `remove`, `add`.

### 4.5 Ícone do app (#90)

Um "Om" em itálico (14°), no fundo `tinta` (#1D1B18). Do O branco sai uma seta verde que sobe ("Me deve"), e o m branco termina numa seta laranja que desce ("Eu devo"): são as cores `aFavor` e `contra` do tema escuro. O M fica embaixo e à direita, cruzando de leve o O, com um recorte da cor do fundo onde passa por cima dele. O O é 20% maior que o m, para ser a letra principal.

Saiu de 10 rodadas de propostas. Ficaram para trás o M dentro do O (lembra a Motorola), a versão de uma cor só (sem o verde, a seta saindo do O lembra o ♂) e o O sem o M (pequeno, lê-se "Oi").

- **Fonte:** `docs/design/icone/gen_icon.py` desenha os SVGs e gera os PNGs de 1024 px em `assets/icon/`; depois, `dart run flutter_launcher_icons` (configurado em `flutter_launcher_icons.yaml`) gera os arquivos de iOS e Android.
- **Android:** ícone adaptativo, com fundo `tinta` e a marca dentro do círculo seguro; nos ícones temáticos (Android 13+), uma versão de uma cor só.
- **iOS 18:** versões para a tela de início escura (fundo transparente) e tingida (em tons de cinza).

---

## 5. Tela a tela

Em todas as telas: área segura de cerca de 48 px no topo e de cerca de 34 px embaixo. Não há status bar nem teclado desenhados. **Todas as telas estão com o teclado fechado** (pedido da rodada 3); com ele aberto, o rodapé sobe e fica logo acima dele (seção 3.3).

### Decisões (`CoresComparacao`, `FontesComparacao`, `PassosComparacao`)
- **`CoresComparacao`** (1346 × 1960): as 3 opções de cor do dinheiro, nos modos claro e escuro, com cartões de saldo, 4 linhas de histórico, as razões de contraste e a simulação de deuteranopia. Título "Cor: decidido verde + laranja vivo (C)"; **decidida: C.**
- **`FontesComparacao`** (1346 × 2240), título "Fonte: decidido Inter (A), peso 700": as 3 fontes candidatas (Inter, Manrope, Space Grotesk) na marca, no cartão da Home, no cartão da Pessoa e nos algarismos 0–9, nos modos claro e escuro. A escolhida (A) tem uma etiqueta e aparece com o ajuste aplicado nas telas; B e C ficam como foram comparadas. Embaixo, a faixa de pesos: o mesmo total em Inter 500, 600, 700 e 800, claro e escuro, com o 700 marcado. É a única prancheta que ainda carrega a Manrope e a Space Grotesk.
- **`PassosComparacao`** (1346 × 1520), título "Indicador de passos: 3 propostas (aplicada: A)": as 3 propostas no cabeçalho do passo 1, com o começo da tela embaixo, nos modos claro e escuro. A, passos com nome (recomendada e aplicada); B, anel de progresso; C, linha contínua. Embaixo, a opção A nos passos 1, 2 e 3.

### Home (`Main`, `HomeConfirmado`, `HomeVazia`, `HomeErro`, `HomeEscuro`)
- **`Main`:**
  - marca "OweMe" sozinha no topo, em Inter 700;
  - cartão "Te devem R$ 1.295,00 · 2 pessoas / Você deve R$ 80,00 · 1 pessoa";
  - título "Pessoas" com o **ícone de pessoa com "+" à direita**;
  - a lista, ordenada assim: quem te deve, do maior valor para o menor; depois quem você deve; quites no fim;
  - o botão flutuante "Anotar".
- **`HomeConfirmado`:** a linha da Ana realçada e com o saldo novo, o total atualizado e o snackbar "Anotado: Almoço, R$ 32,00 para Ana Paula · Desfazer".
- **`HomeVazia`:** "Sua caderneta está em branco", com o botão "Fazer a primeira anotação" e o link "Só adicionar uma pessoa".
- **`HomeErro`:** "Não deu para abrir sua caderneta", com "Tentar de novo". Carregando: não mostrar nada nos primeiros 300 ms; se demorar mais, mostrar linhas-esqueleto.
- **`HomeEscuro`:** os mesmos elementos, com os tokens escuros. "Anotar" leva ao passo 1 no escuro.

### Pessoa (`Pessoa`, `PessoaNegativo`, `PessoaQuites`, `RegistroExcluido`, `PessoaEscuro`)
- **`Pessoa`:**
  - cartão "Ana Paula te deve R$ 95,00" (verde, sem botão dentro);
  - logo depois do número, o **ícone de copiar** (48 px de área de toque);
  - o título "Histórico" com o botão **"↻ Repetições"** à direita;
  - o histórico **por mês**: "Dezembro · 6 anotações · +R$ 95,00 anotado no mês", com Cinema, Streaming (↻ todo mês), Almoço, Uber da volta (Eu devo), Padaria e o pagamento de R$ 300,00 do dia 5;
  - o botão flutuante "Anotar" no canto inferior direito.
  - Tocar numa linha abre o resumo em modo edição (Cinema → `EditarRegistro`; Streaming → `EditarOcorrencia`). O ícone de copiar leva a `PessoaCopiado`; "Repetições", a `PessoaRepeticoes`; "Anotar", ao passo 1, de onde "Me pagou" leva a `AnotarValorPagou`; o lápis, a "Editar pessoa".
- **`PessoaNegativo`:** cartão laranja "Você deve para Marcos R$ 80,00", com o ícone de copiar ao lado do número.
- **`PessoaQuites`:** cartão neutro "Quites", sem o ícone de copiar, e o histórico vazio "Nada anotado com Bia".
- **`RegistroExcluido`:** sem o Cinema, o saldo recalculado (R$ 50,00), o subtotal de dezembro também (+R$ 50,00) e o snackbar "Anotação excluída: Cinema, R$ 45,00 · Desfazer".
- **`PessoaEscuro`:** a `Pessoa` com os tokens escuros.

### Histórico e copiar (`PessoaHistorico`, `PessoaCopiado`)
- **`PessoaHistorico`** (390 × 1500, a tela rolada até o fim): dezembro e novembro abertos e outubro recolhido ("Outubro · 4 anotações · +R$ 180,00 ▾"). Em novembro aparecem as duas repetições: Streaming (↻ todo mês) e Ingresso do show (↻ 2 de 2).
- **`PessoaCopiado`:** a `Pessoa` logo depois de tocar no ícone de copiar: o ícone vira um ✓ azul por cerca de 2 segundos, e o snackbar "Valor copiado" aparece embaixo (o botão Anotar sobe para dar lugar). A área de transferência recebe "R$ 95,00".

### Passo 1: tipo, valor e pessoa (`AnotarValor`, `AnotarValorPagou`, `AnotarValorPaguei`, `PrimeiraAnotacao`, `AnotarErro`, `AnotarValorEscuro`)
- **`AnotarValor`:** "Nova anotação", com o indicador ① Valor — ② Descrição — ③ Confira. Os botões **Me deve · Eu devo · Me pagou**, com Me deve marcado à esquerda; o valor R$ 32,00; "Quem te deve?" com Ana Paula marcada; "Continuar" no rodapé. Tocar em "Me pagou" leva a `AnotarValorPagou`.
- **`AnotarPagouSemPessoa`:** "Me pagou" vindo da Home, antes de escolher a pessoa. Valor vazio, **sem o chip "Tudo"**, com a linha "Escolha quem te pagou: aparece o 'Tudo', que preenche o saldo inteiro" e "Quem te pagou?" sem ninguém marcado. Tocar em Ana Paula leva a `AnotarValorPagou`.
- **`AnotarValorPagou`**, aberto pelo botão "Me pagou" do passo 1: indicador com 2 passos (Valor — Confira), **Me pagou marcado**, "Quem te pagou?" com Ana Paula, **o valor vazio** e, ao lado, o chip **"Tudo: R$ 95,00"**, pronto para 1 toque. Digitar um valor desmarca o chip. Tocar em "Me deve" volta a `AnotarValor`.
- **`AnotarValorPaguei`:** o caso "se aprovado": **4 botões** (Me deve · Eu devo · Me pagou · Eu paguei), Eu paguei marcado à direita, "Para quem você pagou?", com o Marcos, o valor vazio e o chip "Tudo: R$ 80,00".
- **`PrimeiraAnotacao`:** sem pessoas cadastradas, "Quem te deve?" vira um campo de texto, com o placeholder "Nome da pessoa", com a ajuda "Pessoa nova: entra na sua lista quando você anotar".
- **`AnotarErro`:**
  - "Continuar" fica sempre ativo; ao tocar com algo faltando, aparecem "Digite um valor maior que zero." e "Escolha uma pessoa.", e o foco vai para o primeiro problema;
  - os erros só aparecem depois da primeira tentativa;
  - as mensagens de valor vêm do `RecordAmountRules`.
- **`AnotarValorEscuro`:** o `AnotarValor` no escuro. O botão de tipo marcado usa a borda `#93C5FD` (9,4:1).

### Passo 2: descrição (`AnotarDescricao`, `AnotarDescricaoVazia`, `AnotarDescricaoMuitas`, `AnotarDescricaoBusca`, `AnotarDescricaoEstrela`, `AnotarDescricaoEditar`, `AnotarDescricaoEscuro`)
Elementos comuns a todas as variações:
- cabeçalho "Nova anotação" com o indicador ✓ Valor — ② Descrição — ③ Confira;
- linha de contexto "Ana Paula · Me deve · R$ 32,00";
- campo "Descrição (opcional)" com lupa, o placeholder "Escreva ou escolha uma favorita" e **a estrela à direita**;
- o cabeçalho "Favoritas · N", com "Mais usadas primeiro" e "Editar";
- os chips das favoritas;
- no rodapé, **"Continuar"**, sempre com esse rótulo.

O que muda em cada uma:
- **`AnotarDescricao`:** 3 favoritas, estrela apagada (campo vazio) e a dica "Para guardar uma descrição nova, escreva acima e toque na estrela".
- **`AnotarDescricaoVazia`:** a área de favoritas explica a estrela.
- **`AnotarDescricaoMuitas`:** 30 favoritas, que ocupam a tela e rolam.
- **`AnotarDescricaoBusca`:** "presente" escrito, 2 resultados e a estrela vazada (o texto ainda não é favorita).
- **`AnotarDescricaoEstrela`:** "Presente de Natal" escrito, a estrela **cheia e azul**, o chip novo marcado e o snackbar "'Presente de Natal' salva nas favoritas · Desfazer".
- **`AnotarDescricaoEditar`:** cada chip com ✕ (44 px), o botão "Concluir" no cabeçalho, a nota "as anotações antigas não mudam" e o snackbar "'Gasolina' saiu das favoritas · Desfazer".
- **`AnotarDescricaoEscuro`:** o `AnotarDescricao` no escuro.

### Passo 3: confira (`AnotarResumo`, `AnotarResumoPagou`, `AnotarResumoPaguei`, `EditarRegistro`)
No cabeçalho, "Nova anotação" e o indicador ✓ Valor — ✓ Descrição — ③ Confira, com o Confira em destaque (no pagamento, ✓ Valor — ② Confira).
- **`AnotarResumo`:**
  - card com Ana Paula, ↗ Me deve e R$ 32,00 (toque para voltar ao passo 1);
  - a descrição "Almoço" com a estrela acesa (toque na linha para voltar ao passo 2);
  - "Quando", com os chips Hoje / Ontem / Outra data. "Outra data" abre o seletor de data **em português**, com datas futuras bloqueadas;
  - **"Repetir · Não repete"**;
  - o painel "Saldo com Ana Paula · Agora R$ 95,00 te deve → Depois R$ 127,00 te deve";
  - o botão "Anotar".
- **`AnotarResumoPagou`:** ✓ Me pagou, R$ 95,00 "Saldo inteiro", "Como" Pix | Dinheiro (Pix marcado por ser o último método, #45) e o painel "Agora R$ 95,00 → Depois Quites, ninguém deve nada". Pagamentos não têm "Repetir".
- **`AnotarResumoPaguei`:** o mesmo para o Marcos, de "R$ 80,00 você deve" para "Quites".
- **`EditarRegistro`:**
  - título "Editar anotação", com "Ana Paula" embaixo, sem indicador de passo;
  - o valor alterado para R$ 54,00, com "Antes: R$ 45,00";
  - o painel "Agora R$ 95,00 → Depois R$ 104,00";
  - no rodapé, "Excluir" (sem diálogo, com Desfazer) e "Salvar alterações".

### Repetir todo mês (`AnotarRepeticao`, `AnotarResumoRepete`, `PessoaRepeticoes`, `EditarRepeticao`, `EditarOcorrencia`)
- **`AnotarRepeticao`:** sobre o Confira do Tio Carlos (Geladeira, R$ 289,90), a folha "Repetir todo dia 12" com as 3 opções, "por um número de meses" marcada, o contador em "10 meses" e "Última: 12 de setembro de 2027 · total R$ 2.899,00".
- **`AnotarResumoRepete`:** o Confira com "Repetir · Todo dia 12 · por 10 meses" e a nota no painel de saldo: "Depois, mais R$ 289,90 todo dia 12, até 12 de setembro de 2027 (10 de 10)".
- **`PessoaRepeticoes`:** as repetições da Ana Paula. Ativa: Streaming, próxima em 10 de janeiro, 3 anotadas. Encerrada: Ingresso do show, 2 de 2, terminou em 15 de novembro. Embaixo, como criar uma.
- **`EditarRepeticao`:** o Streaming passando de R$ 15,00 para R$ 18,00, com "Antes: R$ 15,00", dia 10, "Sem fim", e o aviso "Vale a partir da próxima, em 10 de janeiro. As 3 já anotadas continuam com R$ 15,00". Rodapé: "Encerrar" e "Salvar".
- **`EditarOcorrencia`:** a anotação de 10 de dezembro do Streaming, com o aviso "Esta anotação veio da repetição Streaming (todo dia 10). Mudar aqui vale só para ela" e o link "Editar a repetição".

### Pessoas (`NovaPessoa`, `NovaPessoaErro`, `EditarPessoa`, `ExcluirPessoa`)
- **`NovaPessoa`:** folha com o campo "Apelido" em foco e o botão "Adicionar". O ✓ do teclado também adiciona.
- **`NovaPessoaErro`:** ao digitar "ana paula", aparece "Você já tem uma pessoa chamada Ana Paula.", com o botão principal "Abrir Ana Paula" (#44).
- **`EditarPessoa`:** apelido, "Salvar" e, separado, "Excluir Ana Paula", com a nota "Apaga também as 16 anotações, as repetições e o saldo." Substitui o menu ⋮.
- **`ExcluirPessoa`:** diálogo "Excluir Ana Paula?", que diz **quantas** anotações (16), **quantas** repetições (2) e **qual** saldo (R$ 95,00) serão apagados.

### Detalhes gerais
- **Apelidos longos** truncam com "…" nos chips e nas linhas.
- **Valores enormes** encolhem com `FittedBox`.
- O layout aguenta fonte do sistema a 1,3×. Com 4 botões de tipo, os rótulos usam 13 px; com fonte grande, quebram em 2 linhas e o botão cresce em altura (`minHeight`, não altura fixa).
- No leitor de tela, cada linha é lida como frase: "Ana Paula te deve 95 reais". Os botões de tipo são lidos como escolha única: "Me deve, selecionado, 3 de 3".

---

## 6. Mapa para o backlog

### 6.1 Issues abertas com label `usability`

| Issue | Cobre? | Como |
|---|---|---|
| **#39** Débito e crédito numa tela só | **Sim, por outro caminho** | Não numa tela só, porque as favoritas precisam de espaço. São 3 passos em vez de 5, iguais para todos os tipos, e o tipo vem marcado num botão visível. Da página da pessoa: 4 toques com favorita (hoje são 6). Sugiro reescrever a issue com o título da lista abaixo. |
| **#40** Saldos e histórico legíveis | Sim | Frases, verde e laranja, sinal +/−, agrupamento por dia, total dividido. |
| **#41** Linguagem simples | Sim, precisa do OK do Jan | Me deve / Eu devo / Me pagou / Eu paguei, mais "Pessoa" e "Anotar". |
| **#42** Rotular ícones das linhas | Sim, por remoção | Os ícones das linhas saem. Os botões só de ícone que sobram ganham `tooltip`. |
| **#43** Enviar pelo ✓ do teclado | Sim | No valor, ✓ = Continuar; no apelido, ✓ = Adicionar/Salvar; na busca, ✓ = Continuar com o texto digitado. |
| **#44** Apelido repetido | Sim | `NovaPessoaErro`, com o atalho "Abrir Ana Paula". |
| **#45** Último método de pagamento | Sim | Pix ou Dinheiro vem do último pagamento registrado. |
| **#46** Pequenos atritos | Sim | Seleção de pessoa como chips (com uma pessoa só, ela vem marcada); favoritas vazias com explicação; placeholder que instrui. |
| #36 Idiomas | Não é foco | Como quase todos os textos mudam, é um bom momento para centralizá-los (`.arb`). |

### 6.2 Issues novas recomendadas (títulos em inglês, como no repositório)

1. **Show record types as visible buttons in step 1 (Me deve, Eu devo, Me pagou), with "Me deve" preselected on the left.**
2. **Reshape the record flow into three steps: value+person, description, review.** Absorve ou substitui a #39.
3. **Show favorite descriptions full-screen with keyboard closed, ordered by usage, with filter.**
4. **Allow removing favorite descriptions (edit mode with undo).** Hoje não existe use case para remover.
5. **Redesign the review screen with balance preview and inline date/method.** Ponto 7.
6. **Move date to the review screen and remove the date step.**
7. **Replace debtor selection screens with person chips in step 1.**
8. **Add a "Tudo: R$ X" chip that fills the full balance in payments (the amount starts empty).**
9. **Add "Eu paguei" (payment sent) as a fourth record type.**
10. **Split the Home total into "Te devem" and "Você deve".**
11. **Group history by day and show signed amounts.**
12. **Add undo after saving or deleting a record; tap a history row to edit.**
13. **Create a person inline from the record flow.**
14. **Localize Material widgets to pt-BR.** Hoje o seletor de data aparece em inglês.
15. **Adopt the new visual tokens (money green/orange, red only for errors and delete, accent `#2563EB` scale, Inter 700 display numerals).**
16. **Add dark mode with semantic money and accent colors.**
17. **Replace the debtor popup menu with an "Editar pessoa" sheet.**
18. **Show a retry state when Home fails to load.**
19. **Fix copy inconsistencies (Remover/Excluir, "em dinheiro", "Salvar", sentence case, "Pessoa").**

Novas na rodada 3:

20. **Keep the primary action of every flow step in `OweMeBottomActionArea` with a fixed label.**
21. **Replace the segmented progress bar with a named step indicator (Valor, Descrição, Confira).**
22. **Favorite a description from the description step (star next to the field).**
23. **Add a copy icon next to the person's balance (pt-BR format, check + "Valor copiado" feedback).**
24. **Group the person history by month with a monthly subtotal.**
25. **Add monthly recurring records (rule, catch-up on app open, day-of-month clamping).**
26. **Add a per-person "Repetições" screen to edit future occurrences or end a recurrence.**
27. **Make the person label in step 1 follow the record type ("Quem te deve?", "Quem te pagou?").**

---

## 7. Notas de implementação em Flutter

### 7.1 Do desenho para os widgets

| No desenho | No Flutter (Material 3) |
|---|---|
| Temas claro e escuro | `ThemeData(useMaterial3: true, colorScheme: ...)`, com `themeMode: ThemeMode.system` |
| Cores de dinheiro, `acentoTexto` | `ThemeExtension<MoneyColors>` (`aFavor` verde, `contra` laranja) e `ThemeExtension<AccentColors>`; o `ColorScheme` não tem lugar para "dinheiro a favor/contra". Erro e excluir usam `ColorScheme.error` (o vermelho `perigo`), que fica separado do laranja |
| Fonte | **Só a Inter, empacotada como asset**, no arquivo variável com os eixos de peso e de tamanho óptico (`Inter[opsz,wght].ttf`). O `google_fonts` baixa da internet, o que não combina com um app que funciona sem rede. |
| Números grandes | `TextStyle(fontSize: 52, height: 56 / 52, fontWeight: FontWeight.w700, letterSpacing: -1.3, fontFeatures: [FontFeature.tabularFigures()], fontVariations: [FontVariation('wght', 700), FontVariation('opsz', 32)])` (no total de 48 px, `letterSpacing: -1.2`). Com fonte variável, o `fontWeight` sozinho nem sempre move o eixo de peso; por isso o `FontVariation('wght', 700)` vai junto, e os dois mudam juntos se o peso mudar. O "R$" é um `TextSpan` à parte, 50% do tamanho, `w500` e `FontVariation('wght', 500)`. A marca usa `w700` e `FontVariation('wght', 700)`. |
| Home e Pessoa | `Scaffold` + `CustomScrollView`, com o botão `FloatingActionButton.extended` "Anotar" |
| Cartão de saldo | widget com altura fixa (`SizedBox(height: 208/116)`), que no futuro pode ir para dentro de um `PageView` |
| Ícone de copiar | dentro do cartão, numa `Row` com o número: `IconButton(icon: Icon(Icons.content_copy, size: 20), tooltip: 'Copiar valor')`, que já tem 48 × 48 de área de toque. Ao tocar: `await Clipboard.setData(ClipboardData(text: MoneyFormatter.toStringCurrency(saldo).replaceAll('\u00A0', ' ')))`, troca o ícone por `Icons.check` (cor `acentoTexto`) e agenda a volta com um `Timer` de 2 s; mostra `SnackBar(content: Text('Valor copiado'), duration: Duration(seconds: 2))` no iPhone e no Android 12 ou mais antigo (no 13+, o sistema já mostra a prévia); e `SemanticsService.announce('Valor copiado: R$ 95,00', TextDirection.ltr)` para o leitor de tela |
| Tocar e segurar no número (complemento) | `GestureDetector(onLongPress: copiar)` em volta do número, com o mesmo retorno |
| Chip "Tudo" | `ChoiceChip(label: Text('Tudo: R\$ 95,00'))` ao lado do campo de valor, visível só com pessoa escolhida e saldo a quitar naquele sentido; ao marcar, preenche o campo com o saldo |
| Histórico por mês | `CustomScrollView` com um `SliverList` de `HistoryItem` (sealed: `MonthHeader`, `RecordItem`), montado por uma função pura a partir das anotações; mês recolhido com um `bool` no estado do BLoC |
| "+" ao lado de "Pessoas" | `IconButton(tooltip: 'Adicionar pessoa')` |
| Passos do registro | **as rotas do wizard atual, remodeladas**: `Navigator.push` entre passos. O indicador é um widget `RecordStepper(current: 1, steps: ['Valor', 'Descrição', 'Confira'])`: uma `Row` de itens (círculo de 20 px com número ou ✓ + `Text` do nome) ligados por traços de 16 px, com `Semantics(label: 'Passo 1 de 3')`. O `Stepper` pronto do Material é um formulário inteiro com conteúdo e botões; aqui só serve o desenho do topo, por isso um widget próprio |
| Rodapé de todos os passos | **`OweMeBottomActionArea`** (já existe, #51) como último filho da `Column` do `Scaffold`, com `resizeToAvoidBottomInset: true` (o padrão): o botão sobe com o teclado sem código extra |
| Passo 1 | 3 widgets `_TypeButton` numa `Row` de `Expanded`, cada um com `InkWell` + `Semantics(selected: ..., inMutuallyExclusiveGroup: true)`; `TextField` de valor (o formatter atual), `textInputAction: TextInputAction.next`; chips `ChoiceChip` numa `ListView` horizontal |
| Passo 2 | `TextField` sem `autofocus` (o teclado fica fechado) numa `Row` com `IconButton(isSelected: ..., icon: Icon(Icons.star_border), selectedIcon: Icon(Icons.star))`; favoritas em `Wrap` de `ActionChip`; em edição, `InputChip(onDeleted: ...)`; filtro com `removeDiacritics` e `toLowerCase()` |
| Passo 3 | `Card.outlined` com `ListTile`s, `ChoiceChip`s de data, `SegmentedButton<PaymentMethod>`, `IconButton` de estrela e o `ListTile` "Repetir" |
| Folha "Repetir" | `showModalBottomSheet` com 3 `RadioListTile`s, dois `IconButton.outlined` (− e +) e um `FilledButton` "Pronto"; devolve a regra escolhida com `Navigator.pop(context, regra)` |
| Repetições e Editar repetição | duas páginas novas, com BLoC próprio (`RecurringRecordsBloc`), registradas como `factory` no `get_it` |
| Outra data | `showDatePicker(locale: Locale('pt','BR'), lastDate: DateTime.now())`, com `flutter_localizations` configurado |
| Desfazer | `SnackBar(action: SnackBarAction(label: 'Desfazer', ...))` |

### 7.2 O que reaproveita o código atual

A rodada 2 é uma **remodelagem do wizard que já existe**, não uma reescrita. Dos 50 arquivos de apresentação ligados ao registro, 24 continuam, remodelados, e 26 são absorvidos ou removidos:

| Hoje | Na rodada 2 |
|---|---|
| `set_owe_record_amount_step_*` (bloc, container, página e 2 widgets: 7 arquivos) | **Passo 1.** Ganha os botões de tipo, os chips de pessoa e o chip "Tudo" no "Me pagou". Passa a servir também para pagamentos. |
| `set_owe_record_description_step_*` (10 arquivos) | **Passo 2.** Teclado fechado, chips em `Wrap`, filtro, ordem por uso e modo edição. A estrela ao lado do campo **já existe** (`08`) e fica. |
| `set_owe_record_info_review_*` (7 arquivos) | **Passo 3.** Layout novo, data e método embutidos, painel "Agora → Depois", estrela, linha "Repetir". Também é a tela de edição. |
| `debtor_selection_*` + as duas páginas e os dois containers de seleção (11 arquivos) | **Saem.** Viram os chips do passo 1. |
| `set_owe_record_date_step_*` (2 arquivos) | **Sai.** A data vai para o passo 3. |
| `set_payment_record_form_*` e `set_payment_record_info_review_*` (13 arquivos) | **Saem.** O pagamento passa pelos mesmos passos 1 e 3. |

O domínio também é reaproveitado:
- `Debtor.withMonetaryRecordAdded(record)` já calcula o "Depois" do painel, e `withMonetaryRecordEdited(...)` faz o mesmo na edição.
- Use cases de adicionar, editar e remover, favoritos por pessoa e por tipo, `RecordAmountRules`, `DescriptionRules`, `NicknameRules`, os rascunhos `OweRecordDraft` e `PaymentRecordDraft` e as extensões `uiMessage` continuam como estão.

### 7.3 O que é novo

- **`RecordKind`** (na presentation): `theyOweMe`, `theyPaidMe`, `iOweThem`, `iPaidThem`, com um mapper para `OweRecord`/`PaymentRecord`, o rótulo, o ícone e o sinal. O valor padrão é `theyOweMe`.
- **Ordem das favoritas por uso:** uma consulta `COUNT(*)` das anotações por descrição, filtrada pela pessoa e pelo tipo, unida à tabela de favoritas. Não precisa de coluna nova.
- **Remover favorita:** use case `RemoveFavoriteDescription` e o método correspondente no repositório. Hoje só existe adicionar.
- **Chip "Tudo":** no "Me pagou", o chip mostra `debtor.totalDebt` quando é positivo e só preenche o valor quando tocado; o campo começa vazio. No "Eu paguei", o mesmo com o saldo negativo, sem o sinal.
- **Desfazer:** o repositório precisa devolver o `id` inserido (hoje devolve `void`).
- **Apelido repetido:** `nicknameExists` no repositório e `DebtorNicknameAlreadyExistsFailure` no use case. Não vai nas *rules*, porque as *rules* do projeto são puras e não acessam dados.
- **"Eu paguei":** `PaymentDirection { received, sent }` em `PaymentRecord`, mais uma coluna nova. Como não há usuários, não precisa de migração.
- **Trocar de família na edição** (por exemplo, de Me deve para Me pagou) significa trocar a entidade. Na fase 2, esses botões de tipo ficam desabilitados no modo edição; depois, a troca pode virar "remove + adiciona" numa transação.
- **Histórico por mês:** uma função pura `buildHistory(List<MonetaryRecord>) → List<HistoryItem>` na apresentação. Ela agrupa por mês e soma "anotado no mês" (Me deve − Eu devo). Não precisa de saldo acumulado. Fácil de testar sem widget, e nada muda no banco.
- **Copiar:** nada no domínio; só a apresentação (o formatter que já existe, mais a troca do espaço U+00A0).

#### Repetição mensal: o esboço de domínio (não implementado)

Uma **repetição** é uma regra que fabrica anotações. As anotações que ela cria são `OweRecord`s normais, com dois campos a mais que dizem de onde vieram.

```dart
// domain/entities/recurring_owe_record.dart  (esboço)
class RecurringOweRecord extends Equatable {
  final int? id;
  final int debtorId;
  final OweType type;               // debt (Me deve) ou credit (Eu devo); pagamento não repete
  final RecordAmount amount;
  final String? description;
  final RecurrenceRule rule;
  final YearMonth? lastGenerated;   // cursor: o último mês já criado
  final DateTime? endedAt;          // preenchido por "Encerrar"
  // create(...) devolve Either<Failure, RecurringOweRecord>, como Debtor e OweRecord
}

// domain/value_objects/recurrence_rule.dart  (esboço)
class RecurrenceRule extends Equatable {
  final DateTime startDate;         // só a data; é a 1ª anotação
  final int dayOfMonth;             // 1..31, guardado como o usuário escolheu
  final int? occurrences;           // null = sem data para acabar; 10 = "por 10 meses"

  /// Data da anotação no mês [period]. Dia 31 vira 28/29 em fevereiro e 30 em abril,
  /// e volta a 31 em março, porque a conta sempre parte de [dayOfMonth].
  DateTime dateFor(YearMonth period) =>
      DateTime(period.year, period.month, min(dayOfMonth, daysInMonth(period)));
}

// OweRecord ganha: int? recurrenceId; YearMonth? recurrencePeriod;
```

- **Validação:** `RecurrenceRules.validate(...)` no padrão do projeto (classe de regras com `Failure?`): dia entre 1 e 31, `occurrences` ≥ 2 quando informado, data inicial não futura.
- **Criar o que venceu:** use case `GenerateDueRecurringRecords(today)`, chamado ao abrir o app e ao voltar do segundo plano (`AppLifecycleListener.onResume`). Para cada repetição ativa, do mês seguinte ao cursor até o mês de hoje: se `dateFor(mes) <= today` e o limite não foi atingido, cria a `OweRecord` com `recurrenceId` e `recurrencePeriod`, atualiza o saldo da pessoa (o `withMonetaryRecordAdded` que já existe) e avança o cursor, **tudo numa transação** do sqflite.
- **Idempotente** (rodar duas vezes dá o mesmo resultado que rodar uma): um índice único `(recurrence_id, recurrence_period)` na tabela de débitos. Se duas chamadas correrem juntas, a segunda falha nesse índice e não duplica nada.
- **Datas só com dia:** sem hora e sem fuso; "hoje" é a data local do aparelho. Se o relógio voltar no tempo, nada é apagado; se pular para a frente, cria o que venceu.
- **Editar a repetição:** muda `amount`, `description`, `dayOfMonth` e `occurrences` só para os próximos meses; o cursor não volta. Se o novo limite for menor do que o já criado, ela termina na hora.
- **Editar ou excluir uma anotação criada:** é uma `OweRecord` comum, então os use cases que já existem servem. Excluir não faz ela voltar, porque o cursor já passou daquele mês.
- **Banco:** tabela nova `recurring_owe_records` e as duas colunas novas na tabela de débitos. Sem migração, porque ainda não há usuários.
- **Por que criar anotações de verdade, e não calcular na hora de mostrar:** saldo, histórico, edição, Desfazer e exclusão já funcionam sobre anotações gravadas. Uma anotação "virtual" obrigaria cada consulta e cada tela a misturar as duas coisas. O custo: quem não abre o app não vê o mês novo, mas, sem notificação, ninguém veria mesmo.

**Nota de DDD:** *linguagem ubíqua* quer dizer código e tela falando as mesmas palavras. Renomear `OweType.debt/credit` para `theyOweMe/iOweThem` é barato agora. Fica como opcional.

### 7.4 Rollout em fases

Cada fase vai para produção sozinha e deixa o app coerente.

**Fase 0: acertos sem mudar o fluxo.** #43, #44, #45, #46, a localização pt-BR e as correções de texto. São PRs pequenos e independentes.

**Fase 1: ler o saldo num relance.**
- Tokens novos: verde e laranja da opção C, o vermelho separado para erro e excluir, e a escala azul com os ajustes da seção 4.1.
- Inter empacotada (arquivo variável) e os tokens de tipografia da seção 4.2.
- Saldo em frase e total dividido.
- "+" de pessoa no título "Pessoas".
- **Histórico por mês**, com subtotal e sinal em cada valor.
- **Ícone de copiar** ao lado do saldo.
- "Pessoas" no lugar de "Devedores".

Os fluxos de registro não mudam. Cobre #40 e parte do #41. As duas funcionalidades novas entram aqui porque só leem dados que já existem.

**Fase 2: o registro em 3 passos.**
- Botões de tipo visíveis (Me deve · Eu devo · Me pagou), com "Me deve" marcado.
- Indicador de passos com nome e o botão de cada passo no `OweMeBottomActionArea`, com rótulo fixo.
- Rótulo da pessoa que acompanha o tipo.
- Chips de pessoa no passo 1.
- Passo 2 com favoritas em tela cheia, ordem por uso, busca, edição e a estrela ao lado do campo.
- Resumo novo com data e método embutidos e o painel "Agora → Depois".
- Edição pelo toque na linha e Desfazer.
- O pagamento passa pelo mesmo fluxo, com o valor vazio e o chip "Tudo".

Saem: seleção de pessoa, passo de data, formulário de pagamento, botões de ação rápida da Home, ícones das linhas e menus ⋮. Cobre #39 (reescrita), #41, #42 e #46.

**Fase 3: casos raros e primeiro uso.** "Eu paguei" (`PaymentDirection` e o 4º botão de tipo), criação de pessoa dentro do fluxo, a nova Home vazia e a folha "Editar pessoa".

**Fase 4: modo escuro e estado de erro.** `ColorScheme`, `MoneyColors` e `AccentColors` escuros, e a Home com "Tentar de novo", junto com o mapeamento de falhas do roadmap.

**Fase 5: repetição mensal.** Domínio (`RecurringOweRecord`, `RecurrenceRule`, `RecurrenceRules`), tabela e colunas novas, `GenerateDueRecurringRecords` na abertura, a linha "Repetir" com a folha, o ↻ no histórico, e as telas "Repetições" e "Editar repetição". É a única fase que mexe no banco além da fase 3. Depende da fase 2 (o Confira novo) e fica por último porque é a maior e a única que roda sozinha, sem o usuário tocar em nada.

---

## 8. Decisões que ficam com o Jan

1. **Cor do dinheiro:** decidida, C (verde + laranja vivo), com erro e excluir em vermelho.
2. **Fonte dos números:** decidida, Inter (A), peso 700, com o ajuste da seção 4.2.
3. **Palavras dos quatro tipos** (#41).
4. **Resumo sempre, ou atalho "favorita salva direto"** depois de usar o fluxo por algumas semanas.
5. **"Eu paguei"** com `PaymentDirection` e um 4º botão de tipo no fim, à direita (recomendado, `AnotarValorPaguei`), ou mapeado como débito, mantendo 3 botões.
6. **Excluir anotação sem diálogo**, só com Desfazer. Excluir pessoa continua com diálogo.
7. **Copiar:** "R$ 95,00" (recomendado) ou só "95,00".
8. **Histórico:** o número do mês é "anotado no mês", Me deve − Eu devo, sem os pagamentos (recomendado), ou o saldo no fim do mês. E meses antigos recolhidos: sim (recomendado) ou tudo aberto.
9. **Repetição, quatro escolhas:**
   - **Criar as anotações de verdade ao abrir o app** (recomendado) ou calcular na hora de mostrar (seção 7.3).
   - **Editar a repetição muda só as próximas** (recomendado), ou perguntar "só esta / esta e as próximas / todas" como os calendários.
   - **Compra parcelada como repetição de N meses** (recomendado: o saldo cresce mês a mês, como a fatura do cartão), ou anotar o total de uma vez.
   - **Repetição só ao anotar** (recomendado), ou também transformar uma anotação antiga em repetição pela edição.

---

## Glossário rápido

- **Algarismos tabulares:** dígitos todos com a mesma largura, para valores alinharem em coluna.
- **Área de transferência:** onde fica o que foi copiado, até ser colado em outro app (`Clipboard` no Flutter).
- **Alvo de toque:** a área que reage ao dedo (mínimo de 48 px).
- **Arquitetura de informação:** o mapa de telas e caminhos.
- **Bottom sheet / folha:** painel que sobe de baixo.
- **Carrossel:** cartões que se trocam arrastando para o lado (`PageView`).
- **Chip:** botão pequeno em forma de pílula.
- **Contraste:** diferença de luminosidade entre texto e fundo (mínimo de 4,5:1 para texto pequeno, 3:1 para texto grande e formas).
- **Deuteranopia:** o tipo mais comum de daltonismo vermelho-verde.
- **Elevação:** a sensação de "estar acima", dada pela sombra.
- **FAB:** botão flutuante da ação principal.
- **Fio:** linha fina de borda ou divisória.
- **Hierarquia visual:** a ordem em que o olho percorre a tela.
- **Idempotente:** que pode rodar várias vezes com o mesmo resultado de rodar uma (criar as repetições ao abrir o app duas vezes não duplica nada).
- **Indicador de passos (stepper):** a linha ① Valor — ② Descrição — ③ Confira no cabeçalho, que diz onde o usuário está no fluxo e o que vem depois.
- **Placeholder:** texto cinza dentro do campo vazio.
- **Repetição / ocorrência:** a regra ("Streaming, todo dia 10") e cada anotação que ela cria (a de 10 de dezembro).
- **Escolha única (radio):** grupo em que marcar uma opção desmarca as outras, como os botões de tipo e as opções da folha "Repetir".
- **Snackbar:** faixa temporária no rodapé.
- **Token:** nome para um valor de design.
- **Zona do polegar:** a parte da tela que o polegar alcança sem esforço segurando o celular com uma mão (embaixo e à direita, para destros).
