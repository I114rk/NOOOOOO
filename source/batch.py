"""Flatten Sculta assemblies to a single draw per prop. Carries the PBR
parameters in UVs and keeps named attachment regions for the skinned cast.
Run after exporting the unmodified .glb files from Sculta.
"""
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
import struct,json,sys,re
masks={'skin':1,'coat':2,'trim':3,'hair':4,'pants':5,'paint':6,'wood':7,'maple':7,'bark':7,'light':8,'flush':9,'fabric':10,'screen':11,'glove':10,'knit':10}
def pack(f):
    b=f.read_bytes()
    n=struct.unpack_from('<I',b,12)[0]
    doc=json.loads(b[20:20+n])
    if doc['asset'].get('generator')=='NEEEET / Sculta':return
    binary=b[n+28:]
    def read(i):
        a=doc['accessors'][i]
        buf=doc['bufferViews'][a['bufferView']]
        k=dict(SCALAR=1,VEC3=3,VEC2=2,VEC4=4)[a['type']]
        t={5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]
        return np.frombuffer(binary,t,k*a['count'],buf.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
    groups={}
    for node in doc['nodes']:
        assert not any(key in node for key in ['matrix','children'])
        rot=Rotation.from_quat(node.get('rotation',[0,0,0,1]))
        sc=np.array(node.get('scale',[1,1,1]))
        key=node['name'].split('_')[0] if f.stem in ['wardrobe','faces'] else f.stem
        tire=f.stem in ['sedan','bus'] and re.match(r'[LR][01](rim|tire|hub|cap|nut)',node['name'])
        if tire:
            if not node['name'].startswith('L0'):continue
            key=f.stem+'_wheel'
        for p in doc['meshes'][node['mesh']]['primitives']:
            m=doc['materials'][p['material']]
            pbr=m['pbrMetallicRoughness']
            v=read(p['attributes']['POSITION'])
            norm=read(p['attributes']['NORMAL'])
            idx=read(p['indices'])
            v=(rot.apply(v*sc)+np.array(node.get('translation',[0,0,0]))).astype('<f4')
            if tire:v-=np.array([-.82,.37,1.38],dtype='<f4')
            norm=rot.apply(norm/sc)
            norm=(norm/np.maximum(np.linalg.norm(norm,axis=1)[:,None],1e-8)).astype('<f4')
            if sc.prod()<0:idx=idx.reshape(-1,3)[:,::-1].reshape(-1,1)
            col=np.tile(np.array(pbr['baseColorFactor'][:3],'<f4'),(len(v),1))
            uv=np.tile(np.array([2*masks.get(m['name'],0)+pbr['metallicFactor'],pbr['roughnessFactor']],'<f4'),(len(v),1))
            groups.setdefault(key,[]).append((v,norm,col,uv,idx))
    views=[];buf=bytearray();acc=[];meshes=[];nodes=[]
    def add(a,t='VEC3',position=False):
        while len(buf)%4:buf.append(0)
        views.append(dict(buffer=0,byteLength=a.nbytes,byteOffset=len(buf),target=34963 if t=='SCALAR' else 34962))
        buf.extend(a.tobytes())
        ent=dict(type=t,componentType=5126 if t!='SCALAR' else (5123 if a.dtype.itemsize==2 else 5125),count=len(a),bufferView=len(views)-1)
        if position:ent.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
        acc.append(ent)
        return len(acc)-1
    nt=0
    for name,lst in groups.items():
        v,n,c,uv,idx=zip(*lst)
        v=np.vstack(v)
        ind=np.vstack([ii.astype('uint32')+int(offset) for ii,offset in zip(idx,np.cumsum([0]+[len(a[0]) for a in lst]))]).astype('uint16' if len(v)<65535 else 'uint32')
        assert ind.max()<len(v)
        nt+=len(ind)//3
        attrs=dict(POSITION=add(v,position=True),NORMAL=add(np.vstack(n)),COLOR_0=add(np.vstack(c)),TEXCOORD_0=add(np.vstack(uv),'VEC2'))
        primitive=dict(attributes=attrs,indices=add(ind,'SCALAR'),mode=4,material=0)
        nodes.append(dict(name=name,mesh=len(meshes)))
        meshes.append(dict(name=name,primitives=[primitive]))
    while len(buf)%4:buf.append(0)
    head=dict(asset=dict(generator="NEEEET / Sculta",version="2.0"),buffers=[dict(byteLength=len(buf))],bufferViews=views,accessors=acc,nodes=nodes,meshes=meshes,scene=0,scenes=[dict(nodes=list(range(len(nodes))))],materials=[dict(name='Enamel',pbrMetallicRoughness=dict(metallicFactor=.15,roughnessFactor=.48))])
    data=json.dumps(head,separators=(',',':')).encode()
    data+=b' '*(-len(data)%4)
    f.write_bytes(struct.pack('<4sIII4s',b'glTF',2,len(data)+len(buf)+28,len(data),b'JSON')+data+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
    print(f.name,'groups',len(groups),'triangles',nt)
for f in sorted((Path(__file__).parent.parent/'models').glob('*.glb')):
    pack(f)
