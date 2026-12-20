# Conduta – site de apresentação

Página única, sem dependências. São só estes arquivos: `index.html`, `styles.css` e `app.js`, mais as imagens em `assets/`.

## Antes de publicar

Abra `app.js` e edite o bloco no topo:

- **`PRICING`**: preço por aluno por mês, mensalidade mínima, taxa de implantação e quantos meses grátis no plano anual. Os valores que estão lá são **exemplos**: defina os seus.
- **`CONTACT`**: e-mail e WhatsApp, só números, com DDI e DDD (ex.: `5567999999999`). Sem eles, a seção de contato mostra "Contato: em breve".

## Vídeo

Salve o vídeo da demonstração como `assets/conduta-demo.mp4`. A seção do vídeo aparece sozinha quando o arquivo existe.

## Imagens

As capturas em `assets/` usam apenas dados fictícios da demonstração, com o nome genérico "Escola Modelo". Não coloque brasões nem dados reais de alunos.

## Como publicar

Qualquer hospedagem de site estático serve, por exemplo GitHub Pages, Netlify ou Cloudflare Pages. No GitHub Pages: em Settings > Pages, escolha a branch `main` e a pasta `/docs`. Em outras hospedagens, envie esta pasta. Depois, aponte o seu domínio (ex.: `conduta.com.br`, registrado no registro.br).
