# PetitQuiz

可在瀏覽器遊玩的筆記閱讀與限時選擇題。題目來自三個主題：部門代號、重要年份、女裝字彙。

## 怎麼玩

1. **閱讀筆記**：三個分頁對應題庫的三個工作頁，看完按「返回」。
2. **開始測驗**：先選一個主題。
   - 每場 10 題、4 個選項，同一列不會重複出現。
   - 每場 3 點生命。答錯，或作答時間到，扣 1 點。
   - 重要年份每題 15 秒，另外兩個主題每題 6 秒。
   - 生命歸零會到戰敗畫面，並列出這次答錯題目的正確答案，可回主選單或去讀筆記。
   - 10 題結束仍有生命，會到勝利畫面。剛才答錯或逾時的題目會列出你的答案和正確答案，接著可以換一個主題或回主選單。

部門代號的「記憶法」只出現在筆記裡，不會拿來出題。

## 在電腦上開啟

安裝 [Godot 4.6.1](https://godotengine.org/download/archive/4.6.1-stable/)（與這個專案相同的版本），用 Godot 開啟本資料夾，按 F5 執行。

網頁版已經匯出在 `docs/`。要在自己的電腦先試，在 `docs` 資料夾執行：

```bash
python -m http.server 8080
```

然後用瀏覽器打開 `http://localhost:8080`。不要直接點兩下 `index.html`，瀏覽器會擋住遊戲檔案。

## 上傳到 GitHub，讓其他裝置用瀏覽器玩

這個匯出關閉了多執行緒，因此 GitHub Pages 不需要額外的安全標頭。

1. 在 GitHub 建立一個新的空倉庫，不要勾選 README。
2. 在這個專案資料夾：

```bash
git init
git add .
git commit -m "Add PetitQuiz web build"
git branch -M main
git remote add origin https://github.com/你的帳號/PetitQuiz.git
git push -u origin main
```

3. 到倉庫的 **Settings → Pages**。
4. **Build and deployment** 選 **Deploy from a branch**。
5. Branch 選 `main`，資料夾選 `/docs`，按 Save。
6. 一兩分鐘後，其他手機或電腦用這個網址開啟：

```text
https://你的帳號.github.io/PetitQuiz/
```

若倉庫名稱不是 `PetitQuiz`，網址最後一段改成倉庫名稱。

## 改題目之後重新發布

編輯 `source/題庫.xlsx`，保留現有的三個工作頁名稱與第一列表頭，然後：

```bash
python tools/import_quiz.py
```

用 Godot 重新匯出 **Web**（輸出路徑維持 `docs/index.html`），再把更新推上 GitHub。Pages 會沿用同一個網址。

字型若要重做子集，見 `tools/subset_font.py`。遊戲內使用的是 SIL Open Font License 1.1 的 Noto Sans CJK TC，授權全文在 `assets/fonts/OFL.txt`。
