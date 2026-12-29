# Testes do MedTrack

Estrutura (3 pastas):

| Pasta | Tipo | Descrição |
|-------|------|-----------|
| `test/unit/` | Unitários | Lógica pura, sem Firebase nem widgets (validação, escalonamento, adesão, prescrições). |
| `test/integration/` | Integração | Serviços e componentes com dependências mockadas (notificações, SOS, link cuidador). |
| `test/system/` | Sistema | Fluxos de UI com `testWidgets` e mocks de ecrãs (navegação, diálogos, formulários). |

## Comandos

```bash
# Todos os testes
flutter test

# Por pasta
flutter test test/unit
flutter test test/integration
flutter test test/system
```
