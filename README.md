# Organizador de Estudos — projeto Flutter para Android

App para organizar os estudos do ENEM: 4 blocos (Linguagens, Ciências Humanas, Ciências da Natureza, Matemática), cada um já com as matérias oficiais criadas como pastas. Cada pasta tem um bloco de notas e um lugar para guardar prints e fotos de exercícios. Tem também uma calculadora e um menu de personalização (fonte).

## Gerar o APK de graça (sem instalar nada no computador)
1. Crie uma conta grátis em github.com e um repositório novo.
2. Descompacte o zip e envie **todos os arquivos** para o repositório, incluindo a pasta `.github` (ela é oculta; se não subir no upload, use "Create new file" e crie `.github/workflows/build-apk.yml` colando o conteúdo do arquivo `build-apk.yml` deste projeto).
3. Abra a aba **Actions**, escolha **Build APK**, clique em **Run workflow** e espere uns 5 a 10 minutos.
4. Baixe o **organizador-estudos-apk** da execução concluída (vem dentro de um zip com o `app-release.apk`).
5. Passe o APK para o celular, abra o arquivo e permita instalar de "fontes desconhecidas".

## Como funciona
- Os dados (pastas, notas, imagens) ficam salvos no próprio celular, num arquivo do app.
- As matérias oficiais de cada bloco já vêm criadas; dá para adicionar, renomear e excluir pastas.
- O bloco de notas salva sozinho enquanto você digita.
- As imagens ficam copiadas dentro da pasta do app, e podem ser abertas em tela cheia ou removidas.
- A calculadora e o menu de personalização (⚙️) ficam no topo da tela.

## Pendências conhecidas
- Nunca foi compilado nem testado num celular de verdade (não há Flutter no ambiente em que foi escrito): se o build falhar, o log da aba Actions mostra o erro.
- Falta a opção de trocar o estilo do fundo (hoje só a fonte é personalizável).
- Falta backup/exportação das notas e imagens.
