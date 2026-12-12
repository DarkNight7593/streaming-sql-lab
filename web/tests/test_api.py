"""Contract checks with a mocked database; no PostgreSQL required."""
import unittest
from unittest.mock import patch
from fastapi.testclient import TestClient
from web import app as module

class ApiTest(unittest.TestCase):
    def setUp(self):
        self.client = TestClient(module.app)

    def test_catalog(self):
        response = self.client.get('/api/queries')
        self.assertEqual(response.status_code, 200)
        entries = response.json()
        self.assertEqual(len(entries), 8)
        self.assertEqual(len({q['id'] for q in entries}), 8)
        for q in entries:
            self.assertTrue(q['sql'].startswith(('SELECT', 'WITH')))
            self.assertNotIn(';', q['sql'])

    @patch('web.app.execute')
    def test_run_and_explain(self, execute):
        execute.return_value = {'columns':['titulo'], 'rows':[['Canción 1']], 'elapsed_ms':1.5,'limit':200,'truncated':False}
        for mode in ['run','explain']:
            res = self.client.post('/api/queries/top-canciones/run',json={'mode':mode})
            self.assertEqual(res.status_code, 200)
            execute.assert_called_with(module.QUERIES['top-canciones']['sql'],mode)
            self.assertEqual(res.json()['rows'], [['Canción 1']])

    @patch('web.app.execute')
    def test_reject_arbitrary_sql(self, execute):
        self.assertEqual(self.client.post('/api/queries/missing/run',json={'mode':'run'}).status_code,404)
        self.assertEqual(self.client.post('/api/queries/top-canciones/run',json={'sql':'DROP TABLE usuario'}).status_code,422)
        self.assertEqual(self.client.post('/api/queries/top-canciones/run',json={'mode':'write'}).status_code,422)
        execute.assert_not_called()

    @patch('web.app.execute')
    def test_health(self, execute):
        execute.return_value={'columns':['usuarios','canciones','interacciones'],'rows':[[1000,1000,1000]]}
        self.assertEqual(self.client.get('/api/health').json()['metrics']['usuarios'],1000)

    def test_frontend(self):
        self.assertIn('Streaming SQL Lab', self.client.get('/').text)
        self.assertEqual(self.client.get('/app.js').status_code,200)

    def test_schema_catalog(self):
        r=self.client.get('/api/schema')
        self.assertEqual(r.status_code,200)
        data=r.json()
        self.assertEqual({k:len(v) for k,v in data.items()}, {'tables':19,'views':3,'triggers':5,'functions':3,'indexes':9,'scripts':7})
        tables={t['name']:t for t in data['tables']}
        self.assertEqual([c['name'] for c in tables['seguir']['columns'] if c['primary']],['artista_id','cliente_id'])
        self.assertEqual(tables['cancion']['columns'][2]['type'],'numeric(8,2)')
        for t in tables.values():
            for rel in t['relations']:
                self.assertIn(rel['target'], [c['name'] for c in tables[rel['table']]['columns']])
        self.assertEqual(self.client.get('/schema.svg').status_code,200)

    @patch('web.app.execute')
    def test_schema_preview_allowlist(self, execute):
        execute.return_value={'columns':['id'],'rows':[[1]],'elapsed_ms':2}
        for kind,name in [('tables','usuario'),('views','v_canciones')]:
            self.assertEqual(self.client.get(f'/api/schema/{kind}/{name}/preview').status_code,200)
            execute.assert_called_with(f'SELECT * FROM streaming."{name}" LIMIT 20','run')
        execute.reset_mock()
        self.assertEqual(self.client.get('/api/schema/tables/missing/preview').status_code,404)
        self.assertEqual(self.client.get('/api/schema/triggers/cambio_duracion/preview').status_code,422)
        execute.assert_not_called()
