"""Opt-in integration checks against the initialized PostgreSQL instance."""
import os
import unittest
from fastapi.testclient import TestClient
from web.app import app

@unittest.skipUnless(os.environ.get('RUN_LIVE_DB_TESTS') == '1', 'requires initialized PostgreSQL')
class LiveDatabaseTest(unittest.TestCase):
    def test_live_queries(self):
        with TestClient(app) as client:
            health = client.get('/api/health')
            self.assertEqual(health.status_code, 200, health.text)
            self.assertGreaterEqual(health.json()['metrics']['usuarios'],1000)
            for query in client.get('/api/queries').json():
                for mode in ('run','explain'):
                    with self.subTest(query=query['id'], mode=mode):
                        response=client.post('/api/queries/'+query['id']+'/run',json={'mode':mode})
                        self.assertEqual(response.status_code,200,response.text)
                        data=response.json()
                        self.assertLessEqual(len(data['rows']),200)
                        if mode=='explain':
                            self.assertTrue(any('Execution Time' in row[0] for row in data['rows']))
                        if mode=='run' and query['id']=='calidad':
                            self.assertEqual(data['rows'],[])

    def test_live_schema_previews(self):
        with TestClient(app) as client:
            catalog=client.get('/api/schema').json()
            for kind in ('tables','views'):
                for obj in catalog[kind]:
                    with self.subTest(kind=kind,name=obj['name']):
                        response=client.get(f"/api/schema/{kind}/{obj['name']}/preview")
                        self.assertEqual(response.status_code,200,response.text)
                        self.assertLessEqual(len(response.json()['rows']),20)
