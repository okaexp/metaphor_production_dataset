// Local demonstration only. No transmission or participant identifiers.
function showPublicCompletion(jsPsych, filename, exportData = null) {
  document.body.innerHTML = '<main style="max-width:720px;margin:4rem auto;text-align:center;font-family:sans-serif"><h2>課題は終了しました。</h2><p>回答はサーバに送信されていません。</p><p>必要な場合のみ、今回の回答をCSVとして端末に保存できます。</p><button class="jspsych-btn" id="mpd-download">CSVを保存（任意）</button></main>';
  document.getElementById('mpd-download').addEventListener('click', () => {
    if (exportData) exportData();
    else jsPsych.data.get().localSave('csv', filename);
  });
}
