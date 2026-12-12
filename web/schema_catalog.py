"""Documentation catalog derived from the versioned, trusted SQL sources.

The parser intentionally targets this project's DDL format, not general SQL.
No user-provided SQL is parsed or executed here.
"""
import re

TABLE_INFO = {
 'usuario':('Identidad','Perfil de usuario sintético'), 'artista':('Identidad','Especialización de usuario artista'), 'cliente':('Identidad','Tipo de suscripción del cliente'), 'seguir':('Identidad','Seguimiento entre clientes y artistas'),
 'lanzamiento':('Catálogo musical','Publicaciones y totales derivados'), 'sencillo':('Catálogo musical','Datos de un sencillo'), 'album':('Catálogo musical','Género del álbum'), 'recopilacion':('Catálogo musical','Temática de recopilación'), 'cancion':('Catálogo musical','Título y duración en minutos'), 'crear':('Catálogo musical','Autoría y colaboración musical'), 'contiene_s':('Catálogo musical','Canciones de sencillos'), 'contiene_a':('Catálogo musical','Canciones de álbumes'), 'contiene_r':('Catálogo musical','Canciones de recopilaciones'),
 'playlist':('Playlists','Colección de canciones de un usuario'), 'contiene_p':('Playlists','Relación entre playlist y canción'),
 'interaccion':('Actividad','Evento de un usuario sobre una canción'), 'resena':('Actividad','Comentario y puntuación'), 'registro':('Actividad','Datos de reproducción'), 'descarga':('Actividad','Formato, tamaño y calidad de descarga'),
}
VIEW_INFO={'v_actividad_diaria':'Actividad, usuarios activos y descargas por fecha.','v_canciones':'Reproducciones e interacciones por canción.','v_artistas':'Canciones y reproducciones completas por artista.'}
FUNCTION_INFO={'actualizar_lanzamiento':'Mantiene cantidad y duración de canciones al insertar, actualizar o eliminar relaciones.','actualizar_playlist':'Mantiene el contador de canciones de una playlist.','propagar_duracion':'Propaga cambios de duración de una canción a sus lanzamientos.'}
SOURCES={'tables':'01_schema.sql','triggers':'02_triggers.sql','views':'03_views.sql','seed':'04_seed.sql','indexes':'05_indexes.sql','reports':'06_reports.sql','init':'init.sql'}

def split_fields(body):
    depth=0; quoted=False; start=0; out=[]
    for i,ch in enumerate(body):
        if ch=="'": quoted=not quoted
        if not quoted:
            if ch=='(': depth+=1
            elif ch==')': depth-=1
            elif ch==',' and depth==0:
                out.append(body[start:i].strip()); start=i+1
    return out+[body[start:].strip()]

def build_catalog(root):
    scripts={k:(root/'sql'/v).read_text(encoding='utf-8') for k,v in SOURCES.items()}
    result={k:[] for k in ('tables','views','triggers','functions','indexes')}
    for m in re.finditer(r'CREATE TABLE (\w+)\s*\((.*?)\);',scripts['tables'],re.S):
        name,body=m.groups(); fields=split_fields(body)
        pk=[]; columns=[]; relations=[]
        for field in fields:
            if field.startswith('PRIMARY KEY'):
                pk.extend(re.search(r'\((.*?)\)',field)[1].replace(' ','').split(',')); continue
            col,typ,rest=re.match(r'(\w+)\s+([\w]+(?:\([^)]*\))?)(.*)',field,re.S).groups()
            if 'PRIMARY KEY' in rest: pk.append(col)
            fk=re.search(r'REFERENCES (\w+)\((\w+)\)',rest)
            if fk: relations.append({'column':col,'table':fk[1],'target':fk[2]})
            columns.append(dict(name=col,type=typ,definition=rest.strip(),reference=f'{fk[1]}.{fk[2]}' if fk else None))
        for c in columns:
            c['primary']=c['name'] in pk
            c['nullable']=not c['primary'] and 'NOT NULL' not in c['definition']
        group,desc=TABLE_INFO[name]
        result['tables'].append(dict(name=name,group=group,description=desc,sql=m[0],columns=columns,relations=relations,source=SOURCES['tables']))
    for m in re.finditer(r'CREATE FUNCTION streaming\.(\w+)\(\).*?END \$\$;',scripts['triggers'],re.S):
        result['functions'].append(dict(name=m[1],description=FUNCTION_INFO[m[1]],sql=m[0],source=SOURCES['triggers']))
    for m in re.finditer(r'CREATE TRIGGER (\w+) (.*?) ON (\w+) FOR EACH ROW (.*?)EXECUTE FUNCTION (?:streaming\.)?(\w+)\([^;]*;',scripts['triggers'],re.S):
        name,event,table,_,fn=m.groups()
        result['triggers'].append(dict(name=name,event=event,table=table,function=fn,description=FUNCTION_INFO[fn],sql=m[0],source=SOURCES['triggers']))
    for m in re.finditer(r'CREATE VIEW (\w+) AS\s+.*?;',scripts['views'],re.S):
        result['views'].append(dict(name=m[1],description=VIEW_INFO[m[1]],sql=m[0],source=SOURCES['views']))
    for m in re.finditer(r'CREATE INDEX IF NOT EXISTS (\w+) ON (\w+)(?: USING (\w+))?\(([^)]*)\);',scripts['indexes']):
        name,table,method,cols=m.groups()
        result['indexes'].append(dict(name=name,table=table,method=method or 'btree',columns=cols,description='Índice secundario definido en el proyecto; no incluye los índices automáticos de PK/UNIQUE.',sql=m[0],source=SOURCES['indexes']))
    if set(t['name'] for t in result['tables'])!=set(TABLE_INFO) or [len(result[k]) for k in ('views','triggers','functions','indexes')]!=[3,5,3,9]:
        raise RuntimeError('El catálogo no coincide con el DDL versionado; revisar el parser.')
    result['scripts']=[dict(name=SOURCES[k],description=d,sql=scripts[k],source=SOURCES[k]) for k,d in [('tables','Esquema y restricciones'),('triggers','Funciones y triggers'),('views','Vistas analíticas'),('seed','Carga sintética'),('indexes','Índices secundarios'),('reports','Consultas de análisis'),('init','Orden de inicialización con psql')]]
    return result
