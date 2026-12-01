import os

os.makedirs("_posts", exist_ok=True)

with open("tudo.txt", "r", encoding="utf-8") as f:
    conteudo = f.read()

posts = conteudo.split("===NOVO_POST===")

for post in posts:
    if "ARQUIVO:" in post:
        linhas = post.strip().split("\n")
        nome_arquivo = linhas[0].replace("ARQUIVO:", "").strip()
        corpo = "\n".join(linhas[1:]).strip()
        
        with open(f"_posts/{nome_arquivo}", "w", encoding="utf-8") as out:
            out.write(corpo)
        print(f"Gerado com sucesso: _posts/{nome_arquivo}")
