# Creates labels, milestones, issues and a project board. Safe to re-run: existing issues are skipped.
$repo = 'Yesh-2516/LettuceEat'
$owner = 'Yesh-2516'

gh auth status
if ($LASTEXITCODE -ne 0) { Write-Error 'Run: gh auth login'; exit 1 }

foreach ($l in 'story','task','stretch','v2','points:1','points:2','points:3','points:5') {
    gh label create $l -R $repo --force
}

$milestones = [ordered]@{
    'Sprint 0: Setup'       = '2026-12-29'
    'Sprint 1: Backend API' = '2027-01-05'
    'Sprint 2: Web UI'      = '2027-01-12'
    'Sprint 3: Ship v1.0'   = '2027-01-19'
}
$have = @(gh api "repos/$repo/milestones?state=all" --jq '.[].title')
foreach ($m in $milestones.Keys) {
    if ($have -notcontains $m) {
        gh api "repos/$repo/milestones" -f title="$m" -f due_on="$($milestones[$m])T18:00:00Z" | Out-Null
    }
}

$board = 'LettuceEat v1'
$num = gh project list --owner $owner --format json --jq ".projects[] | select(.title==`"$board`") | .number"
if (-not $num) { $num = gh project create --owner $owner --title $board --format json --jq '.number' }
if (-not $num) { Write-Error 'No board. Run: gh auth refresh -s project'; exit 1 }

$existing = @(gh issue list -R $repo --state all --limit 200 --json title --jq '.[].title')

function New-Item2($sprint, $labels, $title, $body) {
    if ($existing -contains $title) { return }
    $a = @('issue','create','-R',$repo,'--title',$title,'--body',$body,'--label',$labels)
    if ($sprint) { $a += @('--milestone', $sprint) }
    $url = gh @a
    if ($url) { gh project item-add $num --owner $owner --url $url | Out-Null; Write-Host "Created: $title" }
}

$s0 = 'Sprint 0: Setup'; $s1 = 'Sprint 1: Backend API'; $s2 = 'Sprint 2: Web UI'; $s3 = 'Sprint 3: Ship v1.0'

New-Item2 $s0 'task,points:1' 'Write vision and Definition of Done' 'Done when both are committed under docs/.'
New-Item2 $s0 'task,points:2' 'Draw use case and architecture diagrams' 'Done when both are under docs/.'
New-Item2 $s0 'task,points:1' 'Add CI skeleton and branch protection' 'Done when the test job passes and is required on master.'

New-Item2 $s1 'task,points:3' 'Define recipe JSON format and add 20 recipes' 'Each recipe has ingredients with quantities and units, steps, time, servings, diet tags.'
New-Item2 $s1 'task,points:3' 'SQLite schema, seed script and repository' 'Seed script is repeatable. Services reach data only through the repository.'
New-Item2 $s1 'story,points:5' 'Stories 1-2: match pantry to recipes and show missing items' 'Ranked by match percentage. Each result lists missing items. Unit tests cover case, spaces and empty pantry.'
New-Item2 $s1 'task,points:3' 'API: /recipes/match and /recipes/{id}' 'Valid requests return JSON. Unknown id returns 404.'
New-Item2 $s1 'story,points:2' 'Story 9: CI runs tests on every push' 'Real tests run in CI. Failing tests block merge.'

New-Item2 $s2 'story,points:3' 'Pantry input page with ranked results' 'Ingredients can be added and removed; results update; missing items shown.'
New-Item2 $s2 'story,points:2' 'Story 3: filter by diet and cooking time' 'Filters combine. Empty results show a clear message.'
New-Item2 $s2 'story,points:2' 'Story 4: recipe detail page' 'Shows ingredients, steps, time, servings.'
New-Item2 $s2 'story,points:5' 'Story 5: nutrition per serving' 'Calories, protein, carbs, fat. Source named. Not medical advice note.'
New-Item2 $s2 'story,points:2' 'Story 6: serving scaler' 'Quantities and nutrition recalculate correctly.'
New-Item2 $s2 'task,points:2' 'API integration tests and match sequence diagram' 'Tests run in CI. Diagram under docs/.'

New-Item2 $s3 'story,points:3' 'Story 7: log a meal' 'Entry saved with servings and timestamp, per anonymous browser ID.'
New-Item2 $s3 'story,points:2' 'Story 8: daily calorie and macro totals' 'Totals match logged entries.'
New-Item2 $s3 'story,points:2' 'Story 10: input validation and secrets in env vars' 'No keys in repo. Bad input returns clean errors.'
New-Item2 $s3 'task,points:3' 'Move deployment database to hosted Postgres' 'Food log survives a redeploy.'
New-Item2 $s3 'story,points:3' 'Story 11: deploy to Vercel and Render' 'Public URL works end to end.'
New-Item2 $s3 'task,points:2' 'README, screenshots, demo GIF, tag v1.0, retrospective' 'README credits the original team of four and names data sources.'
New-Item2 $s3 'stretch,points:2' 'Story 12: save favorite recipes' 'Persisted per browser.'

New-Item2 $null 'v2' 'Calorie target calculator' 'Needs activity level and safe lower limits before shipping.'

Write-Host 'Done.'
