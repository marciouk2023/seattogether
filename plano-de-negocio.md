# Plano de Negócio — Plataforma de Reagrupamento de Assentos

**Nome provisório:** *SentaJunto* (BR) / *SeatTogether* (internacional)
**Data:** 19/06/2026
**Status:** Fase 0 — validação e plano (sem desenvolvimento ainda)

---

## 0. A origem (o "porquê")

Em 18/06/2026, num voo **Wizz Air de Istambul (IST) para Londres**, o autor e a esposa — **mesma reserva** — foram alocados em assentos distantes um do outro por **não terem pago** pela seleção de assento. A dor: mesmo sem poder escolher de graça, quando a companhia *atribui* os lugares, faz sentido que membros da **mesma reserva** fiquem próximos. Não ficaram.

Essa experiência não é um azar isolado — é um **padrão de mercado documentado e sob investigação regulatória ativa**. Este plano valida a dor, mapeia tentativas anteriores, analisa o cenário legal e propõe um produto **gratuito, voluntário e legal** para reunir pessoas que viajam juntas, com um caminho de monetização em fases.

---

## 1. Resumo executivo

- **A dor é real, grande e crescente.** Pesquisa da autoridade de aviação britânica (CAA) apontou que **35% dos passageiros da Ryanair** foram separados do grupo com quem viajavam (Emirates 22%, Virgin Atlantic 18%). Apenas ~66% dos passageiros Ryanair sem assento pago sentaram com companheiros → **~1 em cada 3 é separado**.
- **Está virando caso regulatório.** Em **12/06/2026** a CMA (regulador de concorrência do Reino Unido) abriu investigação contra a Ryanair por taxas de assento familiar e "drip pricing". A Espanha já multou **5 companhias low-cost em €179 milhões** (nov/2024), incluindo Ryanair, por cobranças abusivas de bagagem e seleção de assento. Nos EUA, o DOT propôs regra para **sentar crianças com os pais de graça**.
- **Mercado endereçável enorme.** Só Ryanair + Wizz Air carregaram **275 milhões de passageiros em 2025**. Aplicando ~34% de separação, isso é ~**90 milhões de eventos de separação/ano** apenas nessas duas companhias.
- **Já houve tentativas — e nenhuma dominou.** Seateroo, SeatSwapr, Seatero, upseated focaram em **vender/comprar** assentos (modelo de arbitragem). Esbarraram em dois problemas estruturais: **liquidez** (precisa de gente suficiente no *mesmo voo*) e **enforcement** (a tripulação reforça o manifesto da companhia, não o app).
- **A oportunidade diferenciada:** posicionar como **reunião de famílias/casais/amigos** (não arbitragem de assento), **100% gratuito**, **voluntário e legal**, surfando a onda de indignação pública e pressão regulatória. Isso é mais viral, mais defensável e atende um nicho que a regulação **não** resolve (a regra do DOT cobre crianças, não casais/amigos adultos).
- **Recomendação:** Construir um MVP enxuto e gratuito focado em **coordenação de troca voluntária no mesmo voo + ferramentas de "pedido educado"**, atacar primeiro Ryanair/Wizz no eixo Europa, crescer por PR + comunidades + viral, e só então monetizar (doações → freemium → B2B/white-label).
- **Risco #1 a vencer:** liquidez. O plano dedica uma seção inteira a resolver o problema do "ovo e da galinha".

---

## 2. O problema (a dor)

### 2.1 O que acontece
Companhias low-cost "desempacotam" a tarifa: o bilhete básico é barato e tudo o mais é cobrado à parte (bagagem, assento, embarque prioritário). A seleção de assento custa entre **€4,50 e €13,50** na Ryanair; cerca de **£8 (~€9,25) por voo** só para sentar ao lado de um filho de 2–11 anos. Quem não paga é alocado "aleatoriamente" — e, na prática, frequentemente **espalhado pela aeronave**.

### 2.2 A acusação central
Passageiros e reguladores suspeitam que a separação é **deliberada**, para empurrar a venda de assentos. A Ryanair nega ("alocação aleatória; não separamos famílias"), mas admite reservar janelas e corredores para quem paga. O efeito prático sobre o cliente é o mesmo: **stress, brigas a bordo, crianças longe dos pais, casais separados**.

### 2.3 Quem sente a dor (segmentos)
1. **Casais** (caso do autor) — não cobertos por nenhuma regra de "família".
2. **Famílias com crianças** — maior carga emocional e de segurança; já há proteção regulatória parcial (EUA) e pressão (UK/UE).
3. **Grupos de amigos / colegas** — viagens em grupo, despedidas, times.
4. **Cuidadores e pessoas com necessidades especiais** — sentar junto é necessidade, não conforto.
5. **Idosos / pessoas que precisam de assistência de um acompanhante.**

### 2.4 Evidência de demanda (não é hipótese)
- Fóruns como **Mumsnet** e Reddit estão cheios de relatos.
- Casos virais recorrentes na imprensa (Fox News, Daily Mail, Telegraph) de famílias separadas.
- Disposição a pagar já comprovada em apps de swap: passageiros pagariam **US$ 24–34** para trocar de assento; em voos da Delta, média de ~**US$ 150** para sair do assento do meio. Ou seja, **o valor percebido de "sentar onde faz sentido" é alto** — nós vamos entregar isso de graça e capturar valor depois.

---

## 3. Tamanho de mercado

| Métrica | Valor | Fonte/base |
|---|---|---|
| Passageiros Ryanair 2025 | 206,5 M | dados de tráfego 2025 |
| Passageiros Wizz Air 2025 | 68,6 M | dados de tráfego 2025 |
| **Ryanair + Wizz 2025** | **275 M** | soma |
| Taxa de separação (sem assento pago) | ~34% | CAA (66% sentam juntos) |
| **Eventos de separação/ano (só essas 2)** | **~90 M** | estimativa derivada |

- **TAM** (todo o tráfego aéreo global com tarifas desempacotadas e cobrança de assento): centenas de milhões de passageiros/ano. easyJet, Vueling, Norwegian, Volotea, Spirit, Frontier e até legacy carriers cobram seleção de assento.
- **SAM** (Europa low-cost, foco inicial): Ryanair, Wizz, easyJet, Vueling — facilmente **>400 M pax/ano**.
- **SOM** (alvo realista de 3 anos): capturar uma fração de **viajantes em grupo separados nas rotas mais densas** (Reino Unido ↔ Europa, eixo Leste Europeu/Wizz, voos sazonais de férias). Mesmo 1–3% de penetração nos eventos de separação já é uma base de milhões de usuários/ano.

> **Nota honesta:** "evento de separação" ≠ "usuário pagante". A maioria nunca vai pagar. O valor está no **volume, na recorrência sazonal e na intenção altíssima** (a pessoa está com dor *naquele momento*), o que abre monetização indireta (ver Seção 7).

---

## 4. Concorrência e tentativas anteriores (prior art)

| Solução | Modelo | Status / lição |
|---|---|---|
| **Seateroo** (2016, San Diego) | Compra/venda P2P de assento, mín. US$5 + 15% de taxa | Pioneiro; argumentava "não há lei que proíba troca de assento". Nunca escalou. **Lição:** modelo de venda gera fricção legal e de etiqueta. |
| **SeatSwapr** | Troca/venda P2P, taxa no comprador | Permaneceu "work in progress". **Lição:** liquidez mata. |
| **Seatero** | Web, troca em <90s, sem instalar app | Reduz fricção de download, mas mesmo problema de massa crítica. |
| **upseated** (2025, iOS) | App novo de troca | Mercado segue tentando — sinal de que a dor persiste e ninguém resolveu. |
| **KLM "Meet & Seat"** | Social seating (escolher vizinho por perfil) | Iniciativa de **companhia**, não de reagrupamento; mostra abertura a "social seating". |
| **Ferramentas das próprias cias** | Re-seat no check-in/gate | Inconsistente, manual, depende de disponibilidade e boa vontade. |

**Conclusões estratégicas:**
1. **Ninguém venceu** → mercado aberto, mas com armadilhas conhecidas.
2. Todos focaram em **transação paga (arbitragem)**. Ninguém posicionou como **causa social / reunião gratuita**. Esse é o nosso espaço em branco e o ângulo de PR.
3. Os dois assassinos recorrentes: **(a) liquidez** e **(b) enforcement**. Quem não resolver os dois, morre. (Seção 6.)

---

## 5. Cenário legal e regulatório

### 5.1 O que pesa a favor (vento de cauda)
- **Reino Unido (CMA, jun/2026):** investigação ativa sobre taxas de assento familiar e drip pricing. Cria mídia e legitimidade para o problema.
- **Espanha (nov/2024):** multa de **€179 M** a 5 low-cost (Ryanair €107,8 M; Vueling €39,3 M; easyJet €29,1 M) por bagagem e **seleção de assento para dependentes**.
- **EUA (DOT):** regra proposta obriga sentar **crianças ≤13 com os pais sem custo**, quando há assentos adjacentes na compra. Alaska, American, Frontier, JetBlue e United já removeram a taxa antecipando a regra.
- **Tendência clara:** o regulador está do lado do consumidor nesse tema. Nosso produto é **aliado da regulação**, não adversário.

### 5.2 O que exige cuidado (riscos legais)
- **Termos das companhias:** bilhetes/cartões de embarque normalmente são **intransferíveis**, e **vender** assento pode violar os termos. ➜ **Por isso nosso modelo NÃO vende assentos.** Facilitamos **trocas voluntárias e gratuitas** entre passageiros — algo que não há lei proibindo e que companhias toleram (acontece informalmente o tempo todo).
- **Enforcement pela tripulação:** o comissário reforça o **manifesto da companhia**, não acordos paralelos. Trocas só "valem" se os passageiros concordarem fisicamente a bordo (permitido) ou se a companhia atualizar o assento no sistema. ➜ Desenhar o produto para a troca **física voluntária no embarque**, não para "garantir" assento.
- **Dados pessoais (LGPD/GDPR):** lidaremos com itinerários, números de voo, possivelmente cartão de embarque. Exige base legal, consentimento, minimização e segurança desde o dia 1.
- **Restrições de segurança:** saídas de emergência, assentos infantis, distribuição de peso — nunca prometer troca que viole regra de segurança; sempre "sujeito à aprovação da tripulação".
- **Não dar garantia:** comunicar que a plataforma é **best-effort, voluntária e não obrigatória**. Nunca vender "garantia de sentar junto".

---

## 6. A solução proposta

### 6.1 Princípios inegociáveis
1. **Gratuito** na Fase 1 (sem barreira de entrada).
2. **Voluntário** — ninguém é obrigado a ceder assento.
3. **Legal e transparente** — não vende assento, não burla termos, respeita segurança e privacidade.
4. **Pró-cliente e pró-regulação** — postura de "estamos resolvendo o que as companhias criaram".

### 6.2 O que o produto faz (3 camadas)
**Camada A — Reagrupar a própria reserva (utilidade imediata, mesmo sem rede).**
Mesmo sem outro usuário no voo, o app já ajuda:
- Lê o itinerário, mostra o **mapa de assentos**, identifica que o grupo está separado.
- Gera um **"cartão de pedido educado"** (multilíngue) para mostrar ao vizinho ou pedir à tripulação no embarque.
- Dá o **roteiro/checklist** de como pedir re-seat no check-in online, no portão e a bordo (com horários ideais — ex.: check-in T-48h na Wizz/Ryanair).
- Sugere a **melhor moeda de troca** (ex.: "você está num corredor; ofereça-o em troca do assento ao lado do seu cônjuge").

**Camada B — Matching P2P no mesmo voo (efeito de rede).**
- Passageiros registram seu voo + assento + intenção ("quero ficar perto de fulano que está no 28C").
- O sistema **cruza pedidos compatíveis** no mesmo voo e propõe a cadeia de trocas (inclusive trocas em cadeia A→B→C).
- Troca **sempre gratuita e voluntária**; combinada via app, confirmada a bordo.

**Camada C — Mural/comunidade do voo.**
- Um "lobby" por número de voo onde quem topa ajudar se oferece ("tenho 12A, aceito trocar por qualquer assento equivalente para ajudar uma família").
- Reputação/agradecimentos (gamificação leve, "boa ação").

### 6.3 Resolvendo os 2 assassinos
**Liquidez (ovo e galinha):**
- **Valor de jogador único** primeiro (Camada A): o app é útil **mesmo com 1 usuário** no voo. Isso quebra a dependência de massa crítica para a primeira retenção.
- **Concentração geográfica/rota:** lançar em **poucas rotas densas** (ex.: UK↔Espanha/Portugal/Itália no verão; rotas Wizz do Leste Europeu) em vez de "mundo todo". Densidade > cobertura.
- **Sazonalidade:** campanhas em picos (férias escolares, verão europeu, Natal) quando a separação dói mais.
- **Gatilho de rede:** notificar "há outras 3 pessoas no seu voo procurando reagrupar" para criar urgência e prova social.

**Enforcement:**
- Posicionar como **coordenação de troca física voluntária no embarque** (legal e aceita), não como "garantia de assento".
- Roteiros prontos para falar com a tripulação; cartões educados; foco em trocas **equivalentes ou melhores** para o voluntário (reduz atrito).
- Futuro (Fase 3): buscar **API/parceria com companhias** para que a troca seja refletida no sistema delas (B2B).

---

## 7. Modelo de fases e monetização

### Fase 1 — Gratuito (0–12 meses): crescer e provar
- **Objetivo:** base de usuários, retenção, prova de que reagrupamos pessoas de fato.
- **Receita:** zero (intencional).
- **Métricas-chave:** voos cobertos, taxa de reagrupamento bem-sucedido, NPS, virais/compartilhamentos, custo de aquisição orgânico.

### Fase 2 — Doações / "pague quanto quiser" (test de disposição)
- Após uma troca bem-sucedida: *"Conseguimos te reunir. Se ajudou, considere uma doação para manter isto gratuito para outras famílias."*
- Modelos: doação avulsa, "cafézinho" (Buy Me a Coffee/Pix), apoio recorrente (Patreon-like).
- **Por quê:** o momento de **dor resolvida** é o pico de gratidão = maior conversão de doação. Valida willingness-to-pay sem colocar paywall.

### Fase 3 — Monetização sustentável (múltiplas fontes; escolher 2–3)
1. **Freemium / Premium pessoal** — grátis sempre o core; pago: alertas premium, prioridade no matching, monitoramento de voo, suporte multi-trecho, troca em cadeia avançada, multi-família. (Ex.: assinatura barata ou taxa por viagem.)
2. **B2B / White-label para companhias e OTAs** — vender a ferramenta de reagrupamento *como serviço* para companhias/agências que queiram melhorar CX e cumprir regulação (ironia produtiva: ajudar a cia a resolver o problema que ela criou). Maior potencial de receita real.
3. **Afiliados de viagem** — seguro de viagem, eSIM, transfer, hotel, assentos com mais espaço, vendidos no contexto certo (alta intenção). Comissão.
4. **Concierge / serviços pagos pontuais** — "resolvemos seu reagrupamento com a cia para você" (assistência humana premium), proteção de assento, etc.
5. **Dados agregados e anônimos / advocacy** — relatórios sobre práticas de separação por companhia/rota (mídia, reguladores, pesquisa) — com cuidado de privacidade e ética. Pode virar autoridade de marca (PR contínuo).
6. **B2B2C com empregadores/agências corporativas** — viagens corporativas em grupo.

> **Recomendação de sequência:** Fase 2 (doações) valida boa vontade → Fase 3 priorizar **Afiliados + Premium leve** (rápidos) e perseguir **B2B/white-label** como a aposta de receita grande. Evitar o modelo "vender assento" (risco legal/etiqueta que derrubou os antecessores).

---

## 8. Roadmap de desenvolvimento (ponta a ponta)

### 8.1 Etapas
- **MVP (Camada A) — 4 a 8 semanas:** web app/PWA. Usuário cola dados do voo (cia, número, data, assentos do grupo) → app mostra mapa, diagnostica separação, gera cartão de pedido educado multilíngue + checklist de re-seat. **Zero dependência de rede.** Objetivo: validar utilidade e captar e-mails/lista de espera.
- **V1 (Camada B+C) — +8 a 12 semanas:** contas de usuário, "lobby" por voo, matching P2P de trocas voluntárias, notificações, reputação leve. Lançar em rotas-piloto.
- **V2 — Fase 2/3:** apps nativos (iOS/Android) se os números justificarem, doações, premium, integrações de afiliados.
- **V3 — B2B:** API/parcerias com companhias/OTAs (white-label).

### 8.2 Stack sugerida (enxuta, barata, escalável)
- **Front:** Next.js (PWA) — funciona em mobile sem app store no início.
- **Back:** Next API routes ou Node; **Supabase/Postgres** (auth + DB + realtime para o "lobby" do voo).
- **Notificações:** e-mail (Resend) + web push; WhatsApp/Telegram como canal viral.
- **Dados de voo/mapa de assento:** começar **manual/colado pelo usuário**; depois avaliar APIs (ex.: AeroDataBox, SeatGuru-like) — atenção a custo e licença.
- **Infra:** Vercel + Supabase (custo quase zero até escalar).
- **Analytics/privacidade:** PostHog (consentido), conformidade LGPD/GDPR desde o início.

### 8.3 Métricas de validação (gates de decisão)
- MVP: % de usuários que usam o cartão/checklist; % que relatam reagrupamento bem-sucedido; taxa de retorno.
- V1: liquidez por voo (usuários/voo nas rotas-piloto); taxa de match; trocas concretizadas.
- Fase 2: % que doa após sucesso; valor médio.
- Só avançar de fase com **evidência**, não com fé.

---

## 9. Go-to-market (como crescer barato)

1. **PR / "David vs. Golias":** surfar a investigação da CMA e as multas. História pessoal do fundador (casal separado IST→LHR) é ótima isca de imprensa e redes. Pitch: *"Eles separam famílias para cobrar; criamos a ferramenta gratuita que reúne de volta."*
2. **SEO de intenção:** capturar buscas como "ryanair separated seats", "wizz air sit together", "how to sit with family Ryanair free". Conteúdo guia por companhia.
3. **Comunidades:** Mumsnet, Reddit (r/ryanair, r/travel, r/wizzair), grupos de Facebook de viagem/famílias, fóruns de pais.
4. **Viral/UGC:** TikTok/Reels mostrando o "cartão de pedido educado" funcionando; antes/depois de reunir um casal.
5. **Parcerias:** influenciadores de viagem família/casal; ONGs de consumidor; sites de direitos do passageiro.
6. **Loop sazonal:** ativações em férias escolares e verão europeu.

---

## 10. Riscos e mitigação

| Risco | Impacto | Mitigação |
|---|---|---|
| **Liquidez insuficiente** (poucos por voo) | Alto | Valor single-player (Camada A) + foco em rotas densas + sazonalidade |
| **Enforcement da tripulação** | Médio-alto | Trocas físicas voluntárias, não "garantia"; roteiros; futuro B2B com API |
| **Reação/jurídico das companhias** | Médio | Não vender assento; postura pró-consumidor/pró-regulação; comunicação cuidadosa |
| **Regulação resolve o problema** (taxa cai) | Médio | Regra cobre crianças, não casais/amigos; pivotar para nichos não cobertos e B2B |
| **Privacidade/LGPD-GDPR** | Médio | Minimização de dados, consentimento, segurança desde o MVP |
| **Monetização fraca** | Médio | Múltiplas fontes; B2B como aposta grande; validar com doações antes de investir |
| **Etiqueta/abuso** (pedidos chatos, golpes) | Baixo-médio | Sem dinheiro entre usuários (sem fraude de pagamento); reputação; moderação |

---

## 11. Recomendação e próximos passos

**Vale a pena testar.** A dor é real, validada por dados e por reguladores; o mercado é enorme; o ângulo "gratuito + reunião de famílias + pró-regulação" é um espaço em branco que os antecessores (focados em venda de assento) não ocuparam. **Mas** o sucesso depende de vencer **liquidez** e **enforcement** — por isso o MVP começa entregando valor **mesmo com um único usuário**.

**Próximos 30 dias (custo ~zero):**
1. **Validar demanda real**: landing page simples ("Separado da sua família no voo? Te ajudamos a sentar junto — grátis") + captura de e-mail; rodar em 1–2 comunidades e medir conversão.
2. **Entrevistar 10–15 pessoas** que passaram pela dor (começar pela própria rede/relatos online).
3. **Definir as 3–5 rotas-piloto** (densas, sazonais, Ryanair/Wizz).
4. **Especificar e construir o MVP da Camada A** (cartão educado + checklist + diagnóstico de mapa de assentos).
5. **Decidir o nome e registrar** domínio + redes.

> Quando você aprovar este plano, o passo natural é eu te ajudar a montar a **landing page de validação** e o **MVP da Camada A** aqui mesmo no projeto.

---

## Fontes

- [Is Ryanair Deliberately Splitting Up Passengers Who Refuse to Pay for Seat Selection? — Travel Agent Central](https://www.travelagentcentral.com/transportation/ryanair-deliberately-splitting-up-passengers-who-refuse-to-pay-for-seat-selection)
- [Statista — The airlines forcing passengers to sit separately](https://www.statista.com/chart/amp/13870/the-airlines-forcing-passengers-to-sit-separately)
- [Can airlines split children from their parents? — Which?](https://www.which.co.uk/reviews/airlines/article/can-airlines-split-children-from-their-parents-and-how-to-sit-together-aec8b7U3liz0)
- [Regulators investigate Ryanair over controversial family seating fees — Euronews (12/06/2026)](https://www.euronews.com/travel/2026/06/12/regulators-investigate-ryanair-over-controversial-family-seating-fees)
- [Airlines probed over 'confusing' seating policy — BBC](https://feeds.bbci.co.uk/news/uk-42931091)
- [Spain fines five low-cost airlines €179 million for abusive practices — Aviation24.be](https://www.aviation24.be/airlines/ryanair/spain-fines-five-low-cost-airlines-e179-million-for-abusive-practices/)
- [Spain fines five low budget airlines €180m — Euronews](https://www.euronews.com/my-europe/2024/11/22/spain-fines-five-low-budget-airlines-180m-for-abusive-practices)
- [EU says Spain's airline fines over cabin bag fees breach regulations — AOL/Reuters](https://www.aol.com/articles/eu-says-spains-airline-fines-132725138.html)
- [Free family seating on airplanes to be required under new DOT rule — PIRG](https://pirg.org/edfund/updates/free-family-seating-on-airplanes-to-be-required-under-new-dot-rule/)
- [Family Seating in Air Transportation — Federal Register (DOT)](https://www.federalregister.gov/documents/2024/08/09/2024-17323/family-seating-in-air-transportation)
- [Seateroo — God Save The Points](https://www.godsavethepoints.com/seateroo/)
- [App Allows Passengers to Swap and Sell Plane Seats — FlyerTalk](https://www.flyertalk.com/articles/app-allows-passengers-to-swap-and-sell-plane-seats.html)
- [SeatSwapr will help airline passengers trade seats — Isthmus](https://isthmus.com/news/news/seatswapr-will-help-airline-passengers-trade-seats/)
- [Airline Seat Swap Economics 2025 — Mighty Travels](https://www.mightytravels.com/2025/04/airline-seat-swap-economics-how-much-passengers-really-pay-for-in-flight-comfort-in-2025/)
- [upseated — App Store](https://apps.apple.com/ca/app/upseated/id6747818136)
- [European LCCs: Ryanair and Wizz Air carried 275M passengers in 2025 — Trademagazin](https://trademagazin.hu/en/eros-evet-zartak-az-europai-fapadosok-275-millio-utast-szallitott-a-ryanair-es-a-wizz-air-2025-ben/)
