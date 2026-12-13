---
name: run-contract-tests
description: Roda a suíte de testes de contrato do projeto Dark World (tests/test_gameplay_contracts.py) e interpreta falhas. Use antes de qualquer commit e depois de qualquer mudança de código.
---

# Rodar testes de contrato

## Passo a passo
1. No root do repo, rode:
   ```bash
   python3 -m unittest tests.test_gameplay_contracts
   ```
2. Resultado esperado hoje: **288 testes OK (1 skip Pillow)**. O skip do Pillow é normal (dependência opcional do sandbox).
3. Se algo falhar, leia o traceback e identifique qual contrato quebrou:
   - **Contrato evoluiu de propósito** (a fatia mudou comportamento documentado) → evolua o assert, nunca o delete.
   - **Regressão real** (sistema antigo sumiu/comportamento quebrou) → corrija o código, não o teste.
4. Testes Python NÃO validam compilação Java. Antes de push, confira manualmente assinaturas de construtores e colisões de nome parâmetro/campo final (bug já ocorrido: `baseDamage = baseDamage`).

## Quirk crítico
Ao criar/editar testes, NÃO use heredoc bash com escapes `\uXXXX` — eles viram texto literal duplo. Use ferramentas de arquivo com UTF-8 real (`é`, `ã`, `—`) nos asserts, e compare com o mesmo caractere real que está no código Java.
