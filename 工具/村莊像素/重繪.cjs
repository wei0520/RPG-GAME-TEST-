// 在獨立目錄重建 PNG，方便先比對再匯入 Godot。
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')

const output = process.argv[2]
  ? path.resolve(process.argv[2])
  : fs.mkdtempSync(path.join(os.tmpdir(), 'village-'))
fs.mkdirSync(output, { recursive: true })
process.chdir(output)
require('./建築.cjs')
require('./地表.cjs')
console.log('圖稿輸出至', output)
