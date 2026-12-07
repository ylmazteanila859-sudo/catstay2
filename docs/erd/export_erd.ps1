$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$source = Get-Content -Raw (Join-Path $PSScriptRoot 'catstay_erd.mmd')
$entities = [ordered]@{}
$relationships = [System.Collections.Generic.List[object]]::new()
$blockPattern = [regex]::new(
  '(?ms)^\s{4}(?<name>[A-Z_]+)\s*\{\s*(?<fields>.*?)^\s{4}\}'
)
$fieldPattern = [regex]::new(
  '^\s*(?<type>[\w<>]+)\s+(?<name>\w+)(?:\s+(?<key>PK(?:,\s*FK)?|FK))?(?:\s+"(?<note>[^"]*)")?\s*$'
)
$relationshipPattern = [regex]::new(
  '^\s*(?<left>[A-Z_]+)\s+(?<leftCard>\|\||o\|)\s*--\s*(?<rightCard>o\{|\|\||o\|)\s+(?<right>[A-Z_]+)\s*:\s*(?<label>[\w_]+)\s*$'
)

foreach ($block in $blockPattern.Matches($source)) {
  $fields = [System.Collections.Generic.List[object]]::new()
  $path = ''
  foreach ($line in ($block.Groups['fields'].Value -split "`r?`n")) {
    $match = $fieldPattern.Match($line)
    if (-not $match.Success) { continue }
    $note = $match.Groups['note'].Value
    if (-not $path -and $note.Contains('/')) { $path = $note }
    $fields.Add([pscustomobject]@{
      Name = $match.Groups['name'].Value
      Type = $match.Groups['type'].Value
      Key = $match.Groups['key'].Value
    })
  }
  $entities[$block.Groups['name'].Value] = [pscustomobject]@{
    Name = $block.Groups['name'].Value
    Path = $path
    Fields = $fields.ToArray()
  }
}

foreach ($line in ($source -split "`r?`n")) {
  $match = $relationshipPattern.Match($line)
  if (-not $match.Success) { continue }
  $relationships.Add([pscustomobject]@{
    Left = $match.Groups['left'].Value
    LeftCard = $match.Groups['leftCard'].Value
    Right = $match.Groups['right'].Value
    RightCard = $match.Groups['rightCard'].Value
    Label = $match.Groups['label'].Value
  })
}

$order = @(
  'USER_PROFILE', 'LISTING', 'RESERVATION',
  'CONVERSATION', 'MESSAGE', 'FAVORITE',
  'VIEWED_LISTING', 'PRICE_HISTORY', 'ROOM_COMMENT',
  'OWNER_RATING', 'NOTIFICATION', 'ROOM_ALERT',
  'REPORT', 'AUDIT_LOG', 'ANNOUNCEMENT',
  'APP_SETTING'
)
$missing = @($order | Where-Object { -not $entities.Contains($_) })
if ($missing.Count -gt 0) {
  throw "Missing Mermaid entities: $($missing -join ', ')"
}
if ($relationships.Count -eq 0) {
  throw 'No Mermaid relationships with cardinality markers were found.'
}

$foreignKeyTargets = @{
  'LISTING.ownerId' = 'USER_PROFILE'
  'RESERVATION.listingId' = 'LISTING'
  'RESERVATION.studentId' = 'USER_PROFILE'
  'RESERVATION.ownerId' = 'USER_PROFILE'
  'CONVERSATION.listingId' = 'LISTING'
  'CONVERSATION.studentId' = 'USER_PROFILE'
  'CONVERSATION.ownerId' = 'USER_PROFILE'
  'MESSAGE.conversationId' = 'CONVERSATION'
  'MESSAGE.senderId' = 'USER_PROFILE'
  'FAVORITE.userId' = 'USER_PROFILE'
  'FAVORITE.listingId' = 'LISTING'
  'VIEWED_LISTING.userId' = 'USER_PROFILE'
  'VIEWED_LISTING.listingId' = 'LISTING'
  'PRICE_HISTORY.listingId' = 'LISTING'
  'ROOM_COMMENT.listingId' = 'LISTING'
  'ROOM_COMMENT.studentId' = 'USER_PROFILE'
  'OWNER_RATING.ownerId' = 'USER_PROFILE'
  'OWNER_RATING.studentId' = 'USER_PROFILE'
  'OWNER_RATING.listingId' = 'LISTING'
  'OWNER_RATING.reservationId' = 'RESERVATION'
  'NOTIFICATION.toUid' = 'USER_PROFILE'
  'NOTIFICATION.fromUid' = 'USER_PROFILE'
  'NOTIFICATION.listingId' = 'LISTING'
  'NOTIFICATION.convoId' = 'CONVERSATION'
  'ROOM_ALERT.listingId' = 'LISTING'
  'ROOM_ALERT.ownerId' = 'USER_PROFILE'
  'REPORT.listingId' = 'LISTING'
  'REPORT.commenterId' = 'USER_PROFILE'
  'REPORT.reportedBy' = 'USER_PROFILE'
  'AUDIT_LOG.admin' = 'USER_PROFILE'
}

$canvasWidth = 3200
$margin = 70
$columns = 3
$tableWidth = 980
$columnGap = 60
$rowGap = 48
$headerHeight = 42
$pathHeight = 28
$columnHeaderHeight = 30
$fieldHeight = 28
$tableHeaderHeight = $headerHeight + $pathHeight + $columnHeaderHeight
$columnWidths = @(350, 170, 460)
$palette = @(
  @{ Fill = '#e0f2fe'; Stroke = '#0369a1'; Text = '#0c4a6e' },
  @{ Fill = '#dcfce7'; Stroke = '#15803d'; Text = '#14532d' },
  @{ Fill = '#fef3c7'; Stroke = '#b45309'; Text = '#78350f' }
)

$rowHeights = @()
for ($row = 0; $row -lt 6; $row++) {
  $rowCount = 0
  for ($column = 0; $column -lt $columns; $column++) {
    $index = $row * $columns + $column
    if ($index -lt $order.Count) {
      $rowCount = [math]::Max($rowCount, $entities[$order[$index]].Fields.Count)
    }
  }
  $rowHeights += $tableHeaderHeight + $rowCount * $fieldHeight
}

$nodes = @{}
$rowY = $margin + 70
for ($row = 0; $row -lt 6; $row++) {
  for ($column = 0; $column -lt $columns; $column++) {
    $index = $row * $columns + $column
    if ($index -ge $order.Count) { continue }
    $name = $order[$index]
    $nodes[$name] = [pscustomobject]@{
      X = $margin + $column * ($tableWidth + $columnGap)
      Y = $rowY
      Width = $tableWidth
      Height = $tableHeaderHeight + $entities[$name].Fields.Count * $fieldHeight
      Entity = $entities[$name]
      Color = $palette[$column]
    }
  }
  $rowY += $rowHeights[$row] + $rowGap
}

$registryY = $rowY + 10
$registryTitleHeight = 55
$registryHeaderHeight = 44
$registryRowHeight = 34
$canvasHeight = $registryY + $registryTitleHeight + $registryHeaderHeight +
  $relationships.Count * $registryRowHeight + 95
$registryWidths = @(600, 600, 600, 650, 650)
$registryWidth = ($registryWidths | Measure-Object -Sum).Sum
$registryX = [math]::Floor(($canvasWidth - $registryWidth) / 2)

function EscapeXml([string] $value) {
  return [System.Security.SecurityElement]::Escape($value)
}

function EscapePdf([string] $value) {
  return $value.Replace('\', '\\').Replace('(', '\(').Replace(')', '\)')
}

function GetRgb([object] $value) {
  if ($value -is [System.Drawing.Color]) {
    $color = $value
  } else {
    $color = [System.Drawing.ColorTranslator]::FromHtml([string]$value)
  }
  return "$([math]::Round($color.R / 255, 3)) $([math]::Round($color.G / 255, 3)) $([math]::Round($color.B / 255, 3))"
}

$svg = [System.Text.StringBuilder]::new()
[void]$svg.AppendLine("<svg xmlns=`"http://www.w3.org/2000/svg`" width=`"$canvasWidth`" height=`"$canvasHeight`" viewBox=`"0 0 $canvasWidth $canvasHeight`">")
[void]$svg.AppendLine('<rect width="100%" height="100%" fill="#f8fafc"/>')
[void]$svg.AppendLine("<text x=`"$margin`" y=`"$($margin - 28)`" font-family=`"Arial,sans-serif`" font-size=`"26`" font-weight=`"700`" fill=`"#0f172a`">CatStay Firestore ERD - Tables and Cardinality</text>")
[void]$svg.AppendLine("<text x=`"$margin`" y=`"$($margin - 7)`" font-family=`"Arial,sans-serif`" font-size=`"14`" fill=`"#475569`">PK = primary key; FK = foreign key; embedded maps and arrays stay within their Firestore document.</text>")
$image = [System.Drawing.Bitmap]::new($canvasWidth, $canvasHeight)
$graphics = [System.Drawing.Graphics]::FromImage($image)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
$graphics.Clear([System.Drawing.Color]::FromArgb(248, 250, 252))
$titleFont = [System.Drawing.Font]::new('Arial', 24, [System.Drawing.FontStyle]::Bold)
$subtitleFont = [System.Drawing.Font]::new('Arial', 14)
$tableFont = [System.Drawing.Font]::new('Arial', 18, [System.Drawing.FontStyle]::Bold)
$pathFont = [System.Drawing.Font]::new('Arial', 12)
$columnFont = [System.Drawing.Font]::new('Arial', 12, [System.Drawing.FontStyle]::Bold)
$fieldFont = [System.Drawing.Font]::new('Arial', 13)
$registryFont = [System.Drawing.Font]::new('Arial', 14)
$registryTitleFont = [System.Drawing.Font]::new('Arial', 21, [System.Drawing.FontStyle]::Bold)
$inkBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(15, 23, 42))
$mutedBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(71, 85, 105))
$graphics.DrawString('CatStay Firestore ERD - Tables and Cardinality', $titleFont, $inkBrush, $margin, $margin - 50)
$graphics.DrawString('PK = primary key; FK = foreign key; embedded maps and arrays stay within their Firestore document.', $subtitleFont, $mutedBrush, $margin, $margin - 20)

$pdf = [System.Text.StringBuilder]::new()
[void]$pdf.AppendLine('q')
[void]$pdf.AppendLine("0.973 0.980 0.988 rg 0 0 $canvasWidth $canvasHeight re f")
[void]$pdf.AppendLine('0.06 0.09 0.16 rg BT /F1 24 Tf')
[void]$pdf.AppendLine("$margin $($canvasHeight - $margin + 5) Td (CatStay Firestore ERD - Tables and Cardinality) Tj ET")
[void]$pdf.AppendLine('0.28 0.33 0.40 rg BT /F1 12 Tf')
[void]$pdf.AppendLine("$margin $($canvasHeight - $margin - 17) Td (PK = primary key; FK = foreign key; embedded maps and arrays stay within their Firestore document.) Tj ET")

foreach ($name in $order) {
  $node = $nodes[$name]
  $color = $node.Color
  $bottom = $canvasHeight - $node.Y - $node.Height
  $headerBottom = $canvasHeight - $node.Y - $headerHeight
  $pathBottom = $canvasHeight - $node.Y - $headerHeight - $pathHeight
  $svgFill = $color.Fill
  $svgStroke = $color.Stroke
  $svgText = $color.Text
  [void]$svg.AppendLine("<rect x=`"$($node.X)`" y=`"$($node.Y)`" width=`"$($node.Width)`" height=`"$($node.Height)`" fill=`"$svgFill`" stroke=`"$svgStroke`" stroke-width=`"2`"/>")
  [void]$svg.AppendLine("<rect x=`"$($node.X)`" y=`"$($node.Y)`" width=`"$($node.Width)`" height=`"$headerHeight`" fill=`"$svgFill`"/>")
  [void]$svg.AppendLine("<text x=`"$($node.X + 14)`" y=`"$($node.Y + 28)`" font-family=`"Arial,sans-serif`" font-size=`"18`" font-weight=`"700`" fill=`"$svgText`">$(EscapeXml $name)</text>")
  [void]$svg.AppendLine("<text x=`"$($node.X + 14)`" y=`"$($node.Y + 59)`" font-family=`"Arial,sans-serif`" font-size=`"12`" fill=`"$svgText`">$(EscapeXml $node.Entity.Path)</text>")
  $columnY = $node.Y + $headerHeight + $pathHeight
  [void]$svg.AppendLine("<line x1=`"$($node.X)`" y1=`"$($columnY + $columnHeaderHeight)`" x2=`"$($node.X + $node.Width)`" y2=`"$($columnY + $columnHeaderHeight)`" stroke=`"$svgStroke`" stroke-width=`"1`"/>")
  [void]$svg.AppendLine("<text x=`"$($node.X + 12)`" y=`"$($columnY + 20)`" font-family=`"Arial,sans-serif`" font-size=`"12`" font-weight=`"700`" fill=`"$svgText`">COLUMN</text>")
  [void]$svg.AppendLine("<text x=`"$($node.X + $columnWidths[0] + 12)`" y=`"$($columnY + 20)`" font-family=`"Arial,sans-serif`" font-size=`"12`" font-weight=`"700`" fill=`"$svgText`">TYPE</text>")
  [void]$svg.AppendLine("<text x=`"$($node.X + $columnWidths[0] + $columnWidths[1] + 12)`" y=`"$($columnY + 20)`" font-family=`"Arial,sans-serif`" font-size=`"12`" font-weight=`"700`" fill=`"$svgText`">KEY / REFERENCE</text>")

  $fill = [System.Drawing.ColorTranslator]::FromHtml($color.Fill)
  $stroke = [System.Drawing.ColorTranslator]::FromHtml($color.Stroke)
  $textColor = [System.Drawing.ColorTranslator]::FromHtml($color.Text)
  $fillBrush = [System.Drawing.SolidBrush]::new($fill)
  $strokePen = [System.Drawing.Pen]::new($stroke, 2)
  $textBrush = [System.Drawing.SolidBrush]::new($textColor)
  $fieldGridPen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(203, 213, 225), 1)
  $graphics.FillRectangle($fillBrush, $node.X, $node.Y, $node.Width, $node.Height)
  $graphics.DrawRectangle($strokePen, $node.X, $node.Y, $node.Width, $node.Height)
  $graphics.DrawString($name, $tableFont, $textBrush, $node.X + 14, $node.Y + 8)
  $graphics.DrawString($node.Entity.Path, $pathFont, $textBrush, $node.X + 14, $node.Y + $headerHeight + 5)
  $graphics.DrawLine($strokePen, $node.X, $columnY + $columnHeaderHeight, $node.X + $node.Width, $columnY + $columnHeaderHeight)
  $graphics.DrawString('COLUMN', $columnFont, $textBrush, $node.X + 12, $columnY + 6)
  $graphics.DrawString('TYPE', $columnFont, $textBrush, $node.X + $columnWidths[0] + 12, $columnY + 6)
  $graphics.DrawString('KEY / REFERENCE', $columnFont, $textBrush, $node.X + $columnWidths[0] + $columnWidths[1] + 12, $columnY + 6)
  [void]$pdf.AppendLine("$(GetRgb $color.Fill) rg $($node.X) $bottom $($node.Width) $($node.Height) re f")
  [void]$pdf.AppendLine("$(GetRgb $color.Fill) rg $($node.X) $headerBottom $($node.Width) $headerHeight re f")

  for ($i = 0; $i -lt $node.Entity.Fields.Count; $i++) {
    $field = $node.Entity.Fields[$i]
    $fieldY = $columnY + $columnHeaderHeight + $i * $fieldHeight
    $keyText = $field.Key
    $targetKey = "$name.$($field.Name)"
    if ($foreignKeyTargets.ContainsKey($targetKey)) {
      if ($keyText) { $keyText += ' ' }
      $keyText += '-> ' + $foreignKeyTargets[$targetKey]
    }
    [void]$svg.AppendLine("<line x1=`"$($node.X)`" y1=`"$($fieldY + $fieldHeight)`" x2=`"$($node.X + $node.Width)`" y2=`"$($fieldY + $fieldHeight)`" stroke=`"#cbd5e1`" stroke-width=`"1`"/>")
    [void]$svg.AppendLine("<text x=`"$($node.X + 12)`" y=`"$($fieldY + 19)`" font-family=`"Arial,sans-serif`" font-size=`"13`" fill=`"#0f172a`">$(EscapeXml $field.Name)</text>")
    [void]$svg.AppendLine("<text x=`"$($node.X + $columnWidths[0] + 12)`" y=`"$($fieldY + 19)`" font-family=`"Arial,sans-serif`" font-size=`"13`" fill=`"#334155`">$(EscapeXml $field.Type)</text>")
    [void]$svg.AppendLine("<text x=`"$($node.X + $columnWidths[0] + $columnWidths[1] + 12)`" y=`"$($fieldY + 19)`" font-family=`"Arial,sans-serif`" font-size=`"13`" fill=`"#334155`">$(EscapeXml $keyText)</text>")
    $graphics.DrawLine($fieldGridPen, $node.X, $fieldY + $fieldHeight, $node.X + $node.Width, $fieldY + $fieldHeight)
    $graphics.DrawString($field.Name, $fieldFont, $inkBrush, $node.X + 12, $fieldY + 5)
    $graphics.DrawString($field.Type, $fieldFont, $mutedBrush, $node.X + $columnWidths[0] + 12, $fieldY + 5)
    $graphics.DrawString($keyText, $fieldFont, $mutedBrush, $node.X + $columnWidths[0] + $columnWidths[1] + 12, $fieldY + 5)

    $pdfY = $canvasHeight - $fieldY - $fieldHeight + 7
    [void]$pdf.AppendLine("0.80 0.84 0.88 RG 0.5 w $($node.X) $($canvasHeight - $fieldY - $fieldHeight) m $($node.X + $node.Width) $($canvasHeight - $fieldY - $fieldHeight) l S")
    [void]$pdf.AppendLine("0.06 0.09 0.16 rg BT /F1 10 Tf $($node.X + 12) $pdfY Td ($(EscapePdf $field.Name)) Tj ET")
    [void]$pdf.AppendLine("0.20 0.25 0.33 rg BT /F1 10 Tf $($node.X + $columnWidths[0] + 12) $pdfY Td ($(EscapePdf $field.Type)) Tj ET")
    [void]$pdf.AppendLine("0.20 0.25 0.33 rg BT /F1 10 Tf $($node.X + $columnWidths[0] + $columnWidths[1] + 12) $pdfY Td ($(EscapePdf $keyText)) Tj ET")
  }

  $fieldGridPen.Dispose()
  [void]$pdf.AppendLine("$(GetRgb $color.Stroke) RG 1 w $($node.X) $bottom $($node.Width) $($node.Height) re S")
  [void]$pdf.AppendLine("$(GetRgb $textColor) rg BT /F1 15 Tf $($node.X + 14) $($canvasHeight - $node.Y - 28) Td ($(EscapePdf $name)) Tj ET")
  [void]$pdf.AppendLine("$(GetRgb $textColor) rg BT /F1 9 Tf $($node.X + 14) $($canvasHeight - $node.Y - $headerHeight - 18) Td ($(EscapePdf $node.Entity.Path)) Tj ET")
  [void]$pdf.AppendLine("$(GetRgb $textColor) rg BT /F1 9 Tf $($node.X + 12) $($canvasHeight - $columnY - 20) Td (COLUMN) Tj ET")
  [void]$pdf.AppendLine("BT /F1 9 Tf $($node.X + $columnWidths[0] + 12) $($canvasHeight - $columnY - 20) Td (TYPE) Tj ET")
  [void]$pdf.AppendLine("BT /F1 9 Tf $($node.X + $columnWidths[0] + $columnWidths[1] + 12) $($canvasHeight - $columnY - 20) Td (KEY / REFERENCE) Tj ET")
}

$registryColumnNames = @(
  'LEFT TABLE',
  'RELATION / FK',
  'RIGHT TABLE',
  'LEFT CARDINALITY (per right row)',
  'RIGHT CARDINALITY (per left row)'
)
[void]$svg.AppendLine("<text x=`"$registryX`" y=`"$($registryY + 30)`" font-family=`"Arial,sans-serif`" font-size=`"21`" font-weight=`"700`" fill=`"#0f172a`">RELATIONSHIPS AND CARDINALITY</text>")
$graphics.DrawString('RELATIONSHIPS AND CARDINALITY', $registryTitleFont, $inkBrush, $registryX, $registryY + 4)
$registryHeaderY = $registryY + $registryTitleHeight
[void]$svg.AppendLine("<rect x=`"$registryX`" y=`"$registryHeaderY`" width=`"$registryWidth`" height=`"$registryHeaderHeight`" fill=`"#e2e8f0`"/>")
$registryHeaderBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(30, 41, 59))
$graphics.FillRectangle([System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(226, 232, 240)), $registryX, $registryHeaderY, $registryWidth, $registryHeaderHeight)
$registryXOffset = $registryX
for ($i = 0; $i -lt $registryColumnNames.Count; $i++) {
  $header = $registryColumnNames[$i]
  [void]$svg.AppendLine("<text x=`"$($registryXOffset + 12)`" y=`"$($registryHeaderY + 27)`" font-family=`"Arial,sans-serif`" font-size=`"12`" font-weight=`"700`" fill=`"#1e293b`">$(EscapeXml $header)</text>")
  $graphics.DrawString($header, $columnFont, $registryHeaderBrush, $registryXOffset + 12, $registryHeaderY + 12)
  $registryXOffset += $registryWidths[$i]
}
[void]$pdf.AppendLine("0.12 0.16 0.23 rg BT /F1 18 Tf $registryX $($canvasHeight - $registryY - 32) Td (RELATIONSHIPS AND CARDINALITY) Tj ET")
[void]$pdf.AppendLine("0.88 0.91 0.94 rg $registryX $($canvasHeight - $registryHeaderY - $registryHeaderHeight) $registryWidth $registryHeaderHeight re f")
$registryXOffset = $registryX
for ($i = 0; $i -lt $registryColumnNames.Count; $i++) {
  [void]$pdf.AppendLine("0.12 0.16 0.23 rg BT /F1 9 Tf $($registryXOffset + 12) $($canvasHeight - $registryHeaderY - 26) Td ($(EscapePdf $registryColumnNames[$i])) Tj ET")
  $registryXOffset += $registryWidths[$i]
}

function CardinalityLabel([string] $marker) {
  switch ($marker) {
    '||' { return '1' }
    'o|' { return '0..1' }
    '|{' { return '1..*' }
    'o{' { return '0..*' }
    default { throw "Unsupported Mermaid cardinality marker: $marker" }
  }
}

for ($row = 0; $row -lt $relationships.Count; $row++) {
  $relationship = $relationships[$row]
  if (-not $entities.Contains($relationship.Left) -or -not $entities.Contains($relationship.Right)) {
    throw "Relationship references unknown entity: $($relationship.Left) / $($relationship.Right)"
  }
  $cellY = $registryHeaderY + $registryHeaderHeight + $row * $registryRowHeight
  $values = @(
    $relationship.Left,
    $relationship.Label,
    $relationship.Right,
    (CardinalityLabel $relationship.LeftCard),
    (CardinalityLabel $relationship.RightCard)
  )
  if ($row % 2 -eq 1) {
    [void]$svg.AppendLine("<rect x=`"$registryX`" y=`"$cellY`" width=`"$registryWidth`" height=`"$registryRowHeight`" fill=`"#f1f5f9`"/>")
    $graphics.FillRectangle([System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(241, 245, 249)), $registryX, $cellY, $registryWidth, $registryRowHeight)
    [void]$pdf.AppendLine("0.945 0.957 0.976 rg $registryX $($canvasHeight - $cellY - $registryRowHeight) $registryWidth $registryRowHeight re f")
  }
  $registryXOffset = $registryX
  for ($i = 0; $i -lt $values.Count; $i++) {
    $value = [string]$values[$i]
    [void]$svg.AppendLine("<text x=`"$($registryXOffset + 12)`" y=`"$($cellY + 22)`" font-family=`"Arial,sans-serif`" font-size=`"13`" fill=`"#0f172a`">$(EscapeXml $value)</text>")
    $graphics.DrawString($value, $registryFont, $inkBrush, $registryXOffset + 12, $cellY + 8)
    [void]$pdf.AppendLine("0.06 0.09 0.16 rg BT /F1 10 Tf $($registryXOffset + 12) $($canvasHeight - $cellY - 23) Td ($(EscapePdf $value)) Tj ET")
    $registryXOffset += $registryWidths[$i]
  }
  [void]$svg.AppendLine("<line x1=`"$registryX`" y1=`"$($cellY + $registryRowHeight)`" x2=`"$($registryX + $registryWidth)`" y2=`"$($cellY + $registryRowHeight)`" stroke=`"#cbd5e1`" stroke-width=`"1`"/>")
}

$legendY = $registryHeaderY + $registryHeaderHeight + $relationships.Count * $registryRowHeight + 28
$legend = 'Cardinality is shown at each end: 1 = exactly one, 0..1 = optional one, 0..* = zero or more. FK columns name their referenced table.'
[void]$svg.AppendLine("<text x=`"$registryX`" y=`"$legendY`" font-family=`"Arial,sans-serif`" font-size=`"13`" fill=`"#475569`">$(EscapeXml $legend)</text>")
$graphics.DrawString($legend, $subtitleFont, $mutedBrush, $registryX, $legendY - 16)
[void]$pdf.AppendLine("0.28 0.33 0.40 rg BT /F1 11 Tf $registryX $($canvasHeight - $legendY) Td ($(EscapePdf $legend)) Tj ET")
[void]$svg.AppendLine('</svg>')

[System.IO.File]::WriteAllText(
  (Join-Path $PSScriptRoot 'catstay_erd.svg'),
  $svg.ToString(),
  [System.Text.Encoding]::UTF8
)
$image.Save(
  (Join-Path $PSScriptRoot 'catstay_erd.png'),
  [System.Drawing.Imaging.ImageFormat]::Png
)

$graphics.Dispose()
$image.Dispose()
$titleFont.Dispose()
$subtitleFont.Dispose()
$tableFont.Dispose()
$pathFont.Dispose()
$columnFont.Dispose()
$fieldFont.Dispose()
$registryFont.Dispose()
$registryTitleFont.Dispose()
$inkBrush.Dispose()
$mutedBrush.Dispose()
$registryHeaderBrush.Dispose()

[void]$pdf.AppendLine('Q')
$pdfContent = [System.Text.Encoding]::ASCII.GetBytes($pdf.ToString())
$pdfObjects = @(
  '<< /Type /Catalog /Pages 2 0 R >>',
  '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
  "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $canvasWidth $canvasHeight] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
  '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
  "<< /Length $($pdfContent.Length) >>`nstream`n$($pdf.ToString())`nendstream"
)
$pdfBytes = [System.Collections.Generic.List[byte]]::new()
$pdfBytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("%PDF-1.4`n"))
$offsets = [System.Collections.Generic.List[int]]::new()
for ($i = 0; $i -lt $pdfObjects.Count; $i++) {
  $offsets.Add($pdfBytes.Count)
  $pdfBytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("$($i + 1) 0 obj`n$($pdfObjects[$i])`nendobj`n"))
}
$xrefOffset = $pdfBytes.Count
$xref = [System.Text.StringBuilder]::new()
[void]$xref.AppendLine("xref`n0 $($pdfObjects.Count + 1)")
[void]$xref.AppendLine('0000000000 65535 f ')
foreach ($offset in $offsets) {
  [void]$xref.AppendLine(('{0:D10} 00000 n ' -f $offset))
}
[void]$xref.AppendLine("trailer`n<< /Size $($pdfObjects.Count + 1) /Root 1 0 R >>`nstartxref`n$xrefOffset`n%%EOF")
$pdfBytes.AddRange([System.Text.Encoding]::ASCII.GetBytes($xref.ToString()))
[System.IO.File]::WriteAllBytes(
  (Join-Path $PSScriptRoot 'catstay_erd.pdf'),
  $pdfBytes.ToArray()
)

Write-Output "Exported $($order.Count) entities and $($relationships.Count) relationships to SVG, PNG, and PDF."
