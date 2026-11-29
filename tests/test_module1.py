"""Offline checks of the actual Function handlers and seeder. No OCI calls."""
import importlib.util
import io
import json
from pathlib import Path
from types import SimpleNamespace
import unittest
from unittest.mock import Mock, patch
import bcrypt
import oci
ROOT=Path(__file__).resolve().parents[1]
def load(name,path):
 spec=importlib.util.spec_from_file_location(name,ROOT/path)
 m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);return m
api=load('blog_api','modules/module-1/src/backend/func.py')
front=load('blog_front','modules/module-1/src/frontend-function/func.py')
seed=load('seed','modules/module-1/resources/populate-tables.py')
class Context:
 def __init__(self,path='/',method='POST'):self.path=path;self.method=method;self.headers={}
 def RequestURL(self):return self.path
 def Method(self):return self.method
 def Headers(self):return {}
 def SetResponseHeaders(self,headers,status):self.headers=headers;self.status=status
 def Body(self):return None
class BlogTests(unittest.TestCase):
 def setUp(self):
  self.db=Mock(spec=oci.nosql.NosqlClient);api.nosql_client=self.db;api.object_storage_client=Mock()
  self.db.query.return_value=SimpleNamespace(data=SimpleNamespace(items=[{'id':'p1','email':'alice@example.com','role':'user','date':'2026-01-01'}]))
  self.user={'email':'alice@example.com','password':bcrypt.hashpw(b'labpass',bcrypt.gensalt(rounds=4)).decode(),'role':'user','id':'alice','banned':'false','name':'Alice'}
  self.db.get_row.return_value=SimpleNamespace(data=SimpleNamespace(value=self.user))
 def call(self,path,body=None,method='POST'):
  ctx=Context(path,method);r=api.handler(ctx,io.BytesIO(json.dumps(body or {}).encode()));return ctx.status,json.loads(r.response_data)
 def test_login(self):
  s,d=self.call('/login',{'email':'alice@example.com','password':'labpass'});self.assertEqual(s,200);self.assertTrue(d['user']['token'])
 def test_bad_login(self):self.assertEqual(self.call('/login',{'email':'alice@example.com','password':'wrong'})[0],401)
 def test_sdk_primary_key(self):
  api.get_row(api.TABLE_USERS,'alice@example.com');self.db.get_row.assert_called_with(table_name_or_id=api.TABLE_USERS,key=['email:alice@example.com'],compartment_id=api.COMPARTMENT_OCID)
 def test_sdk_query_and_result_shape(self):
  s,d=self.call('/list-posts');self.assertEqual(s,200);self.assertEqual(d['posts'][0]['id'],'p1');self.db.query.assert_called_once()
 def test_registration_keeps_training_mass_assignment(self):
  self.db.get_row.return_value=SimpleNamespace(data=SimpleNamespace(value=None));self.assertEqual(self.call('/register',{'email':'lab@example.com','password':'lab','role':'admin'})[0],201)
  self.assertEqual(self.db.update_row.call_args.kwargs['update_row_details'].value['role'],'admin')
 def test_reflected_xss_retained(self):
  self.assertIn('<img',self.call('/xss',{'search':'<img src=x>'})[1]['html'])
 def test_query_injection_retained(self):
  self.call('/list-posts',{'status':"x' OR 1=1 --"});self.assertIn('OR 1=1',self.db.query.call_args.kwargs['query_details'].statement)
 def test_unauthenticated_user_dump_retained(self):self.assertEqual(self.call('/get-users')[0],200)
 def test_profile_idor_retained(self):
  self.call('/change-profile',{'email':'alice@example.com','name':'Changed'});self.assertEqual(self.db.update_row.call_args.kwargs['update_row_details'].value['name'],'Changed')
 def test_password_reset_idor_retained(self):self.assertEqual(self.call('/reset-password',{'email':'alice@example.com','password':'reset'})[0],200)
 def test_ban_and_unban(self):
  for route in ['/ban-user','/unban-user']:self.assertEqual(self.call(route,{'email':'alice@example.com'})[0],200)
 def test_delete_uses_sdk_key(self):
  self.assertEqual(self.call('/delete-user',{'email':'alice@example.com'})[0],200);self.db.delete_row.assert_called_once()
 def test_ssrf_retained_without_network(self):
  with patch.object(api.http_requests,'get',return_value=SimpleNamespace(status_code=200,text='synthetic',headers={})) as request:
   self.assertEqual(self.call('/ssrf',{'url':'http://127.0.0.1/synthetic'})[0],200);request.assert_called_once()
 def test_unknown_route(self):self.assertEqual(self.call('/not-a-route')[0],404)
 def test_stream_body(self):self.assertEqual(self.call('/xss',{'search':'stream'})[1]['query'],'stream')
 def test_seed_sdk_and_error_propagation(self):
  client=Mock(spec=oci.nosql.NosqlClient);seed.insert_row(client,'lab_users','synthetic',{'email':'lab@example.com'});client.update_row.assert_called_once()
  client.update_row.side_effect=RuntimeError('synthetic');self.assertRaises(RuntimeError,seed.insert_row,client,'lab_users','synthetic',{})
 def test_all_seed_records(self):
  client=Mock(spec=oci.nosql.NosqlClient);seed.seed_users(client,'synthetic','lab_users');self.assertEqual(client.update_row.call_count,5)
  client.reset_mock();seed.seed_posts(client,'synthetic','lab_posts');self.assertEqual(client.update_row.call_count,8)
 def test_frontend_asset_nested_path(self):
  client=Mock();client.get_object.return_value=SimpleNamespace(data=SimpleNamespace(content=b'asset'));front.object_storage_client=client
  ctx=Context('/react/assets/main.js?v=1','GET');r=front.handler(ctx);self.assertEqual(r.response_data,b'asset');self.assertEqual(client.get_object.call_args.kwargs['object_name'],'assets/main.js')
if __name__=='__main__':unittest.main()

class FunctionTransportTests(unittest.IsolatedAsyncioTestCase):
 async def test_real_fdk_request_stream(self):
  from fdk import fixtures
  api.nosql_client=Mock(spec=oci.nosql.NosqlClient)
  api.object_storage_client=Mock()
  api.nosql_client.query.return_value=SimpleNamespace(data=SimpleNamespace(items=[]))
  body,status,headers=await (await fixtures.setup_fn_call(api.handler,request_url='/xss',method='POST',content=b'{"search":"synthetic transport"}'))
  self.assertEqual(status,200);self.assertEqual(json.loads(body)['query'],'synthetic transport')
 async def test_frontend_real_fdk_response(self):
  from fdk import fixtures
  client=Mock();client.get_object.return_value=SimpleNamespace(data=SimpleNamespace(content=b'<html>synthetic</html>'));front.object_storage_client=client
  body,status,headers=await (await fixtures.setup_fn_call(front.handler,request_url='/react',method='GET',content=b''))
  self.assertEqual(status,200);self.assertEqual(body,b'<html>synthetic</html>')
