$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# Each ramp runs from highlight to outline.
$ramps = @{
    abcd = '#b8945f', '#9c7f4e', '#6b5132', '#4d3a22' # Oak
    efgh = '#ffffff', '#c5cbd0', '#818a93', '#414a53' # Iron
    ijkl = '#fcf3a5', '#f7d74c', '#c18b19', '#6b4a07' # Gold
    mnop = '#99ffb7', '#41e479', '#17a64b', '#00521b' # Emerald
    qrst = '#ff7970', '#e8342c', '#ae171b', '#610f17' # Redstone
    uvwx = '#baf9fa', '#7bdddf', '#44aab5', '#206670' # Glass and diamond
    yzAB = '#87adff', '#527cd9', '#3456a2', '#233670' # Lapis
    CDEF = '#fffff6', '#e3e3d9', '#b8b8a8', '#807963' # Paper
    GHIJ = '#d18a4d', '#ac6230', '#824521', '#522a19' # Leather
    KLMN = '#738184', '#4e6164', '#39454f', '#292733' # Ender chest
    OPQR = '#ddfa9b', '#a8d858', '#709f35', '#3b5625' # Lime
}
$palette = [System.Collections.Generic.Dictionary[char,System.Drawing.Color]]::new()
foreach ($ramp in $ramps.GetEnumerator()) {
    for ($shade = 0; $shade -lt $ramp.Key.Length; $shade++) {
        $palette.Add($ramp.Key[$shade], [System.Drawing.ColorTranslator]::FromHtml($ramp.Value[$shade]))
    }
}

# Every character is one pixel. Dots are transparent.
$masks = [ordered]@{
    back = @'
....dd......
...dad......
..daadddddd.
.daaabaaaabd
daabbbbbbbcd
dcbabcbbbccd
.dcccdddddd.
..dcdc......
...dcd......
....dd......
'@
    previous = @'
......hh
.....heh
....hefh
...heffh
..heffgh
.heffgh.
heffgh..
.hgffgh.
..hgffgh
...hgffh
....hgfh
.....hgh
......hh
'@
    next = @'
hh......
heh.....
hefh....
heffh...
hgeffh..
.hgffgh.
..hgffgh
.hgffgh.
hgffgh..
hgfgh...
hggh....
hgh.....
hh......
'@
    close = @'
.tt....tt.
tqrt..tqrt
.tqrrtqrrt
..trrrrrt.
...trrst..
...trsst..
..tqrsrst.
.tqrrttsrt
trst..tsst
.tt....tt.
'@
    info = @'
..BBBBBBB.
.ByzzzzzzB
.ByzCzzAzB
.ByzzzzAzB
.ByDCzzAzB
.ByzCzzAzB
.ByzCzzAzB
.ByDCDzAzB
.BzzzzAzBB
.BBBBAAByB
BCCDDBByAB
.BFFEEEBBB
..BBBBBB..
'@
    search = @'
...llll......
..liijjl.....
.lijuvjkl....
lijuuuvjkl...
lijuvvvwkl...
lijvvvvwkl...
.ljkvwwkl....
.lkjkkkl.....
..lllllbd....
.......dabd..
........dbbd.
.........dccd
..........dd.
'@
    edit_search = @'
..........ee.
........eefge
.......efefgh
......efefghh
.FFFFefefghh.
FCDEeffgggh..
FCDeffgghh...
FCefhhhhEF...
FCgFDDDDDF...
FChDEEEEFF...
FhDDDDDF.....
FDDDDDF......
.FFFFF.......
'@
    clear_search = @'
...llll......
..liijjl.....
.litvvvtkl...
lijvrvrwkl...
lijvvqvwkl...
lijvswswkl...
.ljtwwwtkl...
.lkjkkkl.....
..lllllbd....
.......dabd..
........dbbd.
.........dccd
..........dd.
'@
    undo = @'
...pp........
..pmp........
.pmnppppp....
pmnnmmmmnp...
pnnnnnnnnop..
.ponopppnnop.
..pop...ponop
...pp...ponop
.......pnnop.
...ppppnnop..
...ponooop...
....ppppp....
'@
    favorite_on = @'
......l......
.....lil.....
.....ljl.....
....lijkl....
.llllijkllll.
lijjjijjkkkkl
.ljjjijjkkkl.
..ljjiikkkl..
...ljikkkl...
...ljklkkl...
..ljkl.lkkl..
..lkl...lkl..
..ll.....ll..
'@
    favorite_off = @'
......h......
.....heh.....
.....heh.....
....hf.gh....
.hhhhe.ghhhh.
hefff...ggggh
.hf.......gh.
..hf.....gh..
...hf...gh...
...hgehggh...
..hfgh.hggh..
..hgh...hgh..
..hh.....hh..
'@
    all_recipes = @'
..ddddddddd..
.daaaaaaabcd.
dabbbbbbbbcdd
dcdJIBApodcd.
dbcGHyBmodcd.
dbcHHzApodcd.
dcdJIBApodcd.
dbcaaaaabccdd
dbcBpktJCdcd.
dbcymjrgEdcd.
dbcAolsHEDcd.
dcdBpttJFdcd.
dabbbbbbbccdd
.ddddddddddd.
'@
    favorites = @'
..JJJJJJJJ.
.JGHHHHHHIJ
.JGHHlHHHIJ
.JGHlilHHIJ
.JllijjllIJ
.JlijkkklIJ
.JIljkklIIJ
.JHlklklIIJ
.JHllIllIJJ
.JIIIIJJJHJ
JCCDDJJGHIJ
.JFEEEEEJJJ
..JJJJJJJ..
'@
    recent = @'
...llllll..
..liiijjkl.
.lijjjjkkkl
lijjCCCCjkl
lijCDFDCCkl
lijCDFDDDkl
ljjCDFFFEkl
ljkDDEEEEkl
.ljkkEEEkl.
..lkkkkkl..
...lllll...
'@
    confirm = @'
.........pp.
........pmp.
.......pmnop
......pmnnop
.....pmnnop.
.pp.pmnnop..
pmnpmnnop...
pnnnnnop....
.ponnop.....
..poop......
...pp.......
'@
    cancel = @'
.tt......tt.
tqrt....tqrt
tqrrt..tqrrt
.trrrttqrrt.
..tsrrqrrt..
...trrrrt...
...trrsst...
..tqrrsrst..
.tqrrttsrrt.
tqrrt..tsrst
trst....tsst
.tt......tt.
'@
    clear_list = @'
..hhhh.....
.heffgh....
.he..gfh...
..h..gfh...
.hhhhhghh..
hehggffggh.
hegghgfggh.
.hfgggfgggh
..hefffgggh
...heffgggh
....hffgggh
.....hgggh.
......hhh..
'@
    remove_one = @'
.FFFFFFF..
FCCDDCCEF.
FCDDDCEDEF
FCDDDDFFFF
FCDDDDDDDF
FCDttttttF
FCDqrrrrsF
FCDttttttF
FCDDDDEEEF
FDDDDEEEEF
.FFFFFFFF.
'@
    crafting_table = @'
...ddddddd...
..daaabaabdd.
.dabcbcbcabcd
dabcacacabcbd
dabbcbcbabcbd
daaaaaaaaacdd
dcbbbbbbbdHId
dcbabbabbdHId
dcGJbGJbbdJId
dcHJbHJbbdHId
dcbabbabbdIId
dcbbbcbbbdIJd
dccccccccdd..
.ddddddddd...
'@
    arrow_result = @'
.......hh.....
.......heh....
.......hefh...
hhhhhhhheffh..
heeeeeefffffh.
hffffffffffggh
hgggggggffggh.
hhhhhhhghggh..
.......hggh...
.......hgh....
.......hh.....
'@
    editor = @'
.hhhhhhhhhh...
heffffffffghh.
hgffffffffffgh
.hgffffffffggh
..hggghhhhhhh.
...hgfgh......
....hggh......
...hefghh.....
..hefffggh....
.hffffggggh...
.hhhhhhhhhh...
'@
    save = @'
.........pp.
........pmp.
.......pmnnp
......pmnnop
.....pmnnop.
.pp.pmnnop..
pmnpmnnop...
pnnnnnop....
.ponnop.....
..poop......
...pp.......
'@
    delete = @'
....tttt....
...tqrrst...
.tttrrrsttt.
tqqqqqrrrrst
trrrrrrrrsst
.tttttttttt.
.tqrrrrrsst.
..trtrtrtt..
..trtrtrst..
..trtrtrst..
..trrrrsst..
...tsssst...
....tttt....
'@
    rename = @'
........JJJJJ
.......JGDDEJ
......JGD.DEJ
.....JGDDDEIJ
....JGDDDEIJ.
...JGCDDEIJ..
..JGCDCEIJ...
.JGDDDEIJ....
JGDDDEIJ.....
.JDEIJJ......
..JIJJ.......
...JJ........
'@
    duplicate = @'
.....FFFFFFF..
....FCCDDCCEF.
....FCCDDDCEEF
.FFFFFFFDEFFFF
FCCDDCCEFDDDF.
FCCDDDCEEFEDF.
FCDDDDFFFFEDF.
FCDDDDDDFEEEF.
FCDDDDDDFEEEF.
FCDDDDDDFFFF..
FDDDDDEEF.....
FDDDEEEEF.....
.FFFFFFF......
'@
    toggle_on = @'
.......RR..
......ROPR.
......RPQR.
.....ROPR..
.....RPQR..
.....dcd...
....dbcd...
...dabcdd..
..hehhghhh.
.heffgghffh
heffgffgggh
hgggggghhh.
.hhhhhhh...
'@
    toggle_off = @'
.......ddd...
......dabbd..
....ddabbbbcd
...dabbbccdd.
..hecddd.....
.heffgghhh...
heffgghfffh..
heffgffgggh..
hgggggghhh...
.hhhhhhh.....
'@
    amount_plus = @'
....pppp......
....pmmp......
....pmnop.....
....pmnop.....
pppppmnoppppp.
pmmmmnnnnnnnop
pnnnnnnnnnnnop
poooonnnnoooop
pppppnnoppppp.
....pnnop.....
....pooop.....
....ppppp.....
'@
    amount_minus = @'
tttttttttttttt
tqqqqqqrrrrrst
trrrrrrrrrrsst
tsssssssssssst
tttttttttttttt
'@
    icon = @'
.ddddddddddd.
daaaaaaaaabcd
dabbbbbbbbccd
dabcddddcbccd
dabdIuuIJdccd
dabdIuvxJdccd
dabdIuvxJdccd
dabdIJwxJdccd
dabdIJJJJdccd
dabcdJJJcbccd
dcccccccccccd
.ddddddddddd.
'@
    description = @'
..........ee.
........eefge
.......efefgh
......efefghh
..JJJefefghh.
.JGCCeffggh..
JGCCefhggDJJ.
JCDDfJFCEDEIJ
JCDgEJCCDEDIJ
JDEhDJCDEEIJ.
JJDDDJCDEIIJ.
.JJJDJDIJJJ..
...JJJJJJ....
'@
    category = @'
...dddddddd...
..daaaaaaacdd.
.dabbbbbbacccd
daaaaaaaaaccdd
dcbabbbbbdccdd
dcbabbbbbdccdd
dddddddfffdddd
dcbababfghdcdd
dcbababhhdcdd.
dcbabbbbbdddd.
dcbabbbbbddd..
dccccccccdd...
.ddddddddd....
'@
    reorder = @'
...hhhhhhhh...
..heeeeeeffh..
.hehgggggffgh.
hehgggggfggggh
heffeffggggggh
hgggffggghhhh.
.hgggggghhhh..
..hggggh......
...hgfgh......
....hgghh.....
....hgfggh....
....hhhhhh....
'@
    pick_item = @'
...NNNNNNNN...
..NKKKKKKKMNN.
.NKLLLLLLKMMMN
NKKKKKKKKKMMNN
NMLKLLLLLNMMNN
NMLKMKKMLNMMNN
NNNNNNvuuNNNNN
NMLMLNxvwNLMNN
NMLLMLNxxNMMNN
NMLLLLLLLNNNN.
NMLLLLMLLNNN..
NMMMMMMMMNN...
.NNNNNNNNN....
'@
    reload = @'
.....llllll...
...lliijjkl.l.
..lijjkkkl.lil
.lijll.ljllijl
lijl...lkjjjjl
ljkl....lkkkkl
lkkl....llllll
.llllll...lijl
.ljkkkl..lijkl
.ljjjjl..lijkl
.ljkllkllijkl.
.lkl.ljjjkkl..
..l..lkkkkl...
......llll....
'@
}

$keys = @($masks.Keys) + @('filler', 'footer')
$columns = 5
$cellWidth = 146
$cellHeight = 90
$margin = 12
$headerHeight = 52
$slotSize = 4 * 16
$slotGap = 6
$rows = [int][Math]::Ceiling($keys.Count / $columns)
$sheet = [System.Drawing.Bitmap]::new($columns * $cellWidth + 2 * $margin, $rows * $cellHeight + $headerHeight + $margin)
$graphics = [System.Drawing.Graphics]::FromImage($sheet)
$graphics.Clear([System.Drawing.ColorTranslator]::FromHtml('#202328'))
$graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
$graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
$labelFont = [System.Drawing.Font]::new('Consolas', 10)
$titleFont = [System.Drawing.Font]::new('Consolas', 15, [System.Drawing.FontStyle]::Bold)
$slotBrushes = foreach ($slotColor in '#8b8b8b', '#303030') {
    [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml($slotColor))
}
$center = [System.Drawing.StringFormat]::new()
$center.Alignment = [System.Drawing.StringAlignment]::Center

try {
    $graphics.DrawString('/crafts GUI icons', $titleFont, [System.Drawing.Brushes]::White, 18, 12)
    $graphics.FillRectangle($slotBrushes[0], 460, 17, 12, 12)
    $graphics.DrawString('Light #8B8B8B', $labelFont, [System.Drawing.Brushes]::White, 478, 15)
    $graphics.FillRectangle($slotBrushes[1], 602, 17, 12, 12)
    $graphics.DrawString('Dark #303030', $labelFont, [System.Drawing.Brushes]::White, 620, 15)
    for ($index = 0; $index -lt $keys.Count; $index++) {
        $key = $keys[$index]
        $bitmap = [System.Drawing.Bitmap]::new(16, 16, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {
            if ($key -in 'filler', 'footer') {
                $fill = if ($key -eq 'filler') { '#1d1d1d' } else { '#5a5a5a' }
                $color = [System.Drawing.ColorTranslator]::FromHtml($fill)
                $border = [System.Drawing.ColorTranslator]::FromHtml('#262626')
                for ($y = 0; $y -lt 16; $y++) {
                    for ($x = 0; $x -lt 16; $x++) {
                        $pixel = if ($key -eq 'filler' -and ($x -in 0, 15 -or $y -in 0, 15)) { $border } else { $color }
                        $bitmap.SetPixel($x, $y, $pixel)
                    }
                }
            } else {
                $mask = $masks[$key] -split '\r?\n'
                $width = $mask[0].Length
                if ($width -gt 14 -or $mask.Count -gt 14 -or @($mask | Where-Object { $_.Length -ne $width }).Count) {
                    throw "Invalid mask dimensions: $key"
                }
                $left = [int][Math]::Floor((16 - $width) / 2)
                $top = [int][Math]::Floor((16 - $mask.Count) / 2)
                for ($row = 0; $row -lt $mask.Count; $row++) {
                    for ($column = 0; $column -lt $width; $column++) {
                        $mark = $mask[$row][$column]
                        if ($mark -eq '.') { continue }
                        if (-not $palette.ContainsKey($mark)) { throw "Unknown pixel '$mark' in $key" }
                        $bitmap.SetPixel($left + $column, $top + $row, $palette[$mark])
                    }
                }
            }

            $bitmap.Save((Join-Path $PSScriptRoot "gui_$key.png"), [System.Drawing.Imaging.ImageFormat]::Png)
            $cellX = $margin + ($index % $columns) * $cellWidth
            $cellY = $headerHeight + [int][Math]::Floor($index / $columns) * $cellHeight
            for ($slot = 0; $slot -lt $slotBrushes.Count; $slot++) {
                $iconX = $cellX + 6 + $slot * ($slotSize + $slotGap)
                $graphics.FillRectangle($slotBrushes[$slot], $iconX, $cellY, $slotSize, $slotSize)
                $graphics.DrawImage($bitmap, $iconX, $cellY, $slotSize, $slotSize)
            }
            $labelArea = [System.Drawing.RectangleF]::new($cellX, $cellY + $slotSize + 4, $cellWidth, 18)
            $graphics.DrawString($key, $labelFont, [System.Drawing.Brushes]::White, $labelArea, $center)
        } finally {
            $bitmap.Dispose()
        }
    }
    $sheet.Save((Join-Path $PSScriptRoot 'contact-sheet.png'), [System.Drawing.Imaging.ImageFormat]::Png)
} finally {
    $center.Dispose()
    foreach ($brush in $slotBrushes) { $brush.Dispose() }
    $titleFont.Dispose()
    $labelFont.Dispose()
    $graphics.Dispose()
    $sheet.Dispose()
}
