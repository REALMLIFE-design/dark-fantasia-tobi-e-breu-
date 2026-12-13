# Casas exploráveis — Vila do Carvalho e Cidade de Pedra

As casas principais destas duas povoações agora usam paredes segmentadas, abertura física de porta e mobiliário interior leve. O jogador pode atravessar a entrada sem teleporte ou carregamento de outra cena.

- Piso interno, paredes laterais/traseira e segmentos de fachada têm colisões separadas.
- A abertura central da fachada permanece livre para entrada e saída.
- Cama, mesa, baú decorativo e luz quente compõem o interior.
- As fachadas, telhados e paleta painterly existentes são preservados.
- A implementação evita criar interiores em mapas separados e mantém o custo de carregamento baixo.

A validação final exige os testes Python do workflow, importação e execução da cena no Godot 4.3, além de inspeção em Android físico.