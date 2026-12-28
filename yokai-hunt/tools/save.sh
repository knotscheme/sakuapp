# 保存：bash tools/save.sh "言葉" … commit して push。別の会話の分が先にあれば取り込む（強制はしない）
cd "$(dirname "$0")/.."; B=claude/relaxed-einstein-siyabu
git add -A . && git commit -qm "$1

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_011G5VfCLC8yWXhXWb9iFGUU"
timeout 40 git push -q origin HEAD:$B 2>/dev/null || { timeout 40 git fetch -q origin $B && echo 取り込んだ: && git log --oneline HEAD..FETCH_HEAD && git merge -q --no-edit FETCH_HEAD && timeout 40 git push -q origin HEAD:$B; }
git fetch -q origin $B; git status -sb | head -5
