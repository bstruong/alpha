#!/usr/bin/env node
// Idempotently applies the balanced-brace fallback tool parser to pi's OpenAI completions provider.
// This allows models like Qwen 2.5 Coder (which emit markdown JSON tool calls in text delta)
// to have their tool invocations properly recognized by the Pi harness.

const fs = require('fs');
const path = require('path');

const targetFiles = [
  path.join(__dirname, '..', 'node_modules/@earendil-works/pi-coding-agent/dist/bundle/chunks/openai-completions-OSRCWAAA.js'),
  path.join(__dirname, '..', 'node_modules/@earendil-works/pi-ai/dist/api/openai-completions.js')
];

const fallbackCode = `if(!blocks.some(b=>b.type==="toolCall")){for(let block of blocks){if(block.type==="text"&&block.text){let depth=0,start=-1,inStr=!1,esc=!1,found=[];for(let i=0;i<block.text.length;i++){let ch=block.text[i];if(esc){esc=!1;continue}if(ch==="\\\\"){esc=!0;continue}if(ch==='"'){inStr=!inStr;continue}if(!inStr){if(ch==="{")depth===0&&(start=i),depth++;else if(ch==="}"){depth--;if(depth===0&&start!==-1){let raw=block.text.slice(start,i+1);try{let p=JSON.parse(raw);p&&(p.name||p.tool)&&["read","write","edit","bash"].includes(p.name||p.tool)&&found.push({name:p.name||p.tool,args:p.arguments||p.parameters||p.args||{},raw})}catch(e){}start=-1}}}}if(found.length>0){let cIdx=0;for(let f of found){let callId=\`call_\${Date.now()}_\${cIdx++}_\${Math.random().toString(36).substring(2,7)}\`,toolBlock={type:"toolCall",id:callId,name:f.name,arguments:f.args,partialArgs:JSON.stringify(f.args)};blocks.push(toolBlock),stream2.push({type:"toolcall_start",contentIndex:getContentIndex(toolBlock),partial:output}),block.text=block.text.replace(f.raw,"").replace(/\`\`\`(?:json)?|\`\`\`|<\\/?(?:function-calls|tool_call|tools)>/gi,"").trim()}output.stopReason="toolUse"}}}}for(let block of blocks)finishBlock(block);`;

// llama.cpp timings live on the final SSE chunk (often empty choices + usage).
const timingsPatches = [
  ['chunk.usage&&(output.usage=parseChunkUsage(chunk.usage,model));let choice=',
   'chunk.usage&&(output.usage=parseChunkUsage(chunk.usage,model)),chunk.timings&&typeof chunk.timings=="object"&&(output.timings=chunk.timings);let choice='],
  ['if (chunk.usage) {\n                    output.usage = parseChunkUsage(chunk.usage, model);\n                }\n                const choice = Array.isArray(chunk.choices) ? chunk.choices[0] : undefined;',
   'if (chunk.usage) {\n                    output.usage = parseChunkUsage(chunk.usage, model);\n                }\n                if (chunk.timings && typeof chunk.timings === "object") {\n                    output.timings = chunk.timings;\n                }\n                const choice = Array.isArray(chunk.choices) ? chunk.choices[0] : undefined;']
];

for (const filePath of targetFiles) {
  if (!fs.existsSync(filePath)) {
    console.warn(`[patch] File not found: ${filePath}`);
    continue;
  }

  let content = fs.readFileSync(filePath, 'utf8');
  let changed = false;

  if (!content.includes('let depth=0,start=-1,inStr=!1,esc=!1,found=[];')) {
    const standardPattern = /for\(let block of blocks\)finishBlock\(block\);/;
    if (standardPattern.test(content)) {
      content = content.replace(standardPattern, fallbackCode);
      changed = true;
      console.log(`[patch] Tool parser patched: ${filePath}`);
    } else {
      console.warn(`[patch] Tool parser pattern not found in: ${filePath}`);
    }
  } else {
    console.log(`[patch] Tool parser already patched: ${filePath}`);
  }

  if (!(content.includes('output.timings=chunk.timings') || content.includes('output.timings = chunk.timings'))) {
    const hit = timingsPatches.find(([find]) => content.includes(find));
    if (hit) {
      content = content.replace(hit[0], hit[1]);
      changed = true;
      console.log(`[patch] Timings patched: ${filePath}`);
    } else {
      console.warn(`[patch] Timings pattern not found in: ${filePath}`);
    }
  } else {
    console.log(`[patch] Timings already patched: ${filePath}`);
  }

  if (changed) fs.writeFileSync(filePath, content, 'utf8');
}
