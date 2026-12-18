// Local game-derivative optimization. Never overwrites downloaded Meshy sources.
// npm install --prefix builds/asset-tools --no-audit --no-fund meshoptimizer@1.3.0
import fs from 'node:fs';
import { MeshoptSimplifier as simplify } from '../builds/asset-tools/node_modules/meshoptimizer/index.js';
await simplify.ready;
const widths={SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT4:16};
const types={5121:Uint8Array,5123:Uint16Array,5125:Uint32Array,5126:Float32Array};
const jobs=fs.readdirSync('assets/three_d/characters').filter(x=>x.endsWith('.glb')).map(x=>[
  `assets/three_d/characters/${x}`,`assets/three_d/characters/${x}`,24000,true]);
for(const name of ['temple','barracks','oak']) {
  const path=`assets/third_party/meshy/${name}_source.glb`;
  if(fs.existsSync(path)) jobs.push([path,`assets/three_d/environment/${name}.glb`,name==='oak'?6000:30000,false]);
}
for(const name of ['staff','mace','bow','dagger','shield','rock']) {
  const path=`assets/third_party/meshy/${name}_source.glb`;
  if(fs.existsSync(path)) jobs.push([path,`assets/three_d/${name==='rock'?'environment':'weapons'}/${name}.glb`,name==='rock'?4000:3000,false]);
}
fs.mkdirSync('assets/three_d/environment',{recursive:true});
fs.mkdirSync('assets/three_d/weapons',{recursive:true});
const report=[];
for(const [input,output,target,skin] of jobs) {
  const file=fs.readFileSync(input), size=file.readUInt32LE(12);
  const doc=JSON.parse(file.subarray(20,20+size).toString());
  const original=file.subarray(28+size);
  let chunks=[original], length=original.length;
  const read=index=>{
    const a=doc.accessors[index],v=doc.bufferViews[a.bufferView],Type=types[a.componentType];
    if(v.byteStride)throw Error('Interleaved input requires explicit adapter');
    const bytes=original.subarray((v.byteOffset||0)+(a.byteOffset||0),(v.byteOffset||0)+(a.byteOffset||0)+a.count*widths[a.type]*Type.BYTES_PER_ELEMENT);
    return new Type(Uint8Array.from(bytes).buffer);
  };
  const append=(values,type,component)=>{
    const pad=(4-length%4)%4;if(pad){chunks.push(Buffer.alloc(pad));length+=pad;}
    const view=doc.bufferViews.length;
    const bytes=Buffer.from(values.buffer,values.byteOffset,values.byteLength);
    doc.bufferViews.push({buffer:0,byteOffset:length,byteLength:bytes.length});chunks.push(bytes);length+=bytes.length;
    const a={bufferView:view,componentType:component,type,count:values.length/widths[type]};
    if(type==='VEC3'){
      a.min=[Infinity,Infinity,Infinity];a.max=[-Infinity,-Infinity,-Infinity];
      for(let i=0;i<values.length;i++){const j=i%3;a.min[j]=Math.min(a.min[j],values[i]);a.max[j]=Math.max(a.max[j],values[i]);}
    }
    doc.accessors.push(a);return doc.accessors.length-1;
  };
  let before=0,after=0,maxError=0;
  const total=doc.meshes.reduce((n,m)=>n+m.primitives.reduce((s,p)=>s+doc.accessors[p.indices].count,0),0);
  for(const mesh of doc.meshes)for(const p of mesh.primitives){
    const indices=Uint32Array.from(read(p.indices)),positions=Float32Array.from(read(p.attributes.POSITION));
    before+=indices.length/3;
    const desired=Math.min(indices.length,Math.max(300,Math.floor(target*3*indices.length/total/3)*3));
    const tree=input.endsWith('oak_source.glb');
    const [result,error]=simplify.simplify(indices,positions,3,desired,tree?0.03:skin?0.006:0.008,tree?['Prune','Permissive']:['LockBorder',...(skin?['RegularizeLight']:[])]);
    maxError=Math.max(maxError,error);after+=result.length/3;
    const [remap,count]=simplify.compactMesh(result);
    for(const [name,index] of Object.entries(p.attributes)){
      const a=doc.accessors[index],values=read(index),w=widths[a.type],Type=types[a.componentType];
      const compact=new Type(count*w);
      for(let old=0;old<remap.length;old++)if(remap[old]<count)compact.set(values.subarray(old*w,(old+1)*w),remap[old]*w);
      p.attributes[name]=append(compact,a.type,a.componentType);
    }
    p.indices=append(result,'SCALAR',5125);
  }
  const data=Buffer.concat(chunks);
  const used=new Set();
  for(const m of doc.meshes)for(const p of m.primitives){used.add(p.indices);Object.values(p.attributes).forEach(x=>used.add(x));}
  for(const s of doc.skins||[])used.add(s.inverseBindMatrices);
  for(const a of doc.animations||[])for(const s of a.samplers){used.add(s.input);used.add(s.output);}
  const accessorMap=new Map([...used].sort((a,b)=>a-b).map((old,i)=>[old,i]));
  const accessors=[...accessorMap.keys()].map(i=>doc.accessors[i]);
  const views=new Set(accessors.map(a=>a.bufferView));
  for(const img of doc.images||[])if(img.bufferView!==undefined)views.add(img.bufferView);
  const viewMap=new Map([...views].sort((a,b)=>a-b).map((old,i)=>[old,i]));
  const compactChunks=[],newViews=[];let offset=0;
  for(const old of viewMap.keys()){
    const view={...doc.bufferViews[old]},pad=(4-offset%4)%4;
    if(pad){compactChunks.push(Buffer.alloc(pad));offset+=pad;}
    compactChunks.push(data.subarray(view.byteOffset||0,(view.byteOffset||0)+view.byteLength));
    view.byteOffset=offset;offset+=view.byteLength;newViews.push(view);
  }
  for(const a of accessors)a.bufferView=viewMap.get(a.bufferView);
  for(const img of doc.images||[])if(img.bufferView!==undefined)img.bufferView=viewMap.get(img.bufferView);
  for(const m of doc.meshes)for(const p of m.primitives){p.indices=accessorMap.get(p.indices);for(const key in p.attributes)p.attributes[key]=accessorMap.get(p.attributes[key]);}
  for(const s of doc.skins||[])s.inverseBindMatrices=accessorMap.get(s.inverseBindMatrices);
  for(const a of doc.animations||[])for(const s of a.samplers){s.input=accessorMap.get(s.input);s.output=accessorMap.get(s.output);}
  doc.accessors=accessors;doc.bufferViews=newViews;doc.buffers=[{byteLength:offset}];
  const json=Buffer.from(JSON.stringify(doc)),jsonPad=Buffer.alloc((4-json.length%4)%4,32);
  const binary=Buffer.concat(compactChunks),binPad=Buffer.alloc((4-binary.length%4)%4);
  const header=Buffer.alloc(20);header.writeUInt32LE(0x46546c67,0);header.writeUInt32LE(2,4);
  header.writeUInt32LE(28+json.length+jsonPad.length+binary.length+binPad.length,8);
  header.writeUInt32LE(json.length+jsonPad.length,12);header.write('JSON',16);
  const binHeader=Buffer.alloc(8);binHeader.writeUInt32LE(binary.length+binPad.length,0);binHeader.write('BIN\0',4);
  fs.writeFileSync(output,Buffer.concat([header,json,jsonPad,binHeader,binary,binPad]));
  report.push({input,output,triangles_before:before,triangles_after:after,max_relative_error:maxError,bytes:fs.statSync(output).size});
}
fs.writeFileSync('assets/three_d/optimization-report.json',JSON.stringify(report,null,2));
console.log(JSON.stringify(report,null,2));
