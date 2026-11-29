"""Guard against replacing the full range with a partial exercise."""
from pathlib import Path
import re
import unittest
ROOT=Path(__file__).resolve().parents[1]
class FullRangeTests(unittest.TestCase):
 def test_module1_cloud_services(self):
  text=(ROOT/'modules/module-1/main.tf').read_text()
  for kind in ['oci_identity_compartment','oci_core_instance','oci_functions_application','oci_functions_function','oci_apigateway_gateway','oci_apigateway_deployment','oci_nosql_table','oci_objectstorage_bucket','oci_objectstorage_preauthrequest','oci_identity_dynamic_group','oci_identity_policy']:
   self.assertIn('resource "'+kind+'"',text)
 def test_module2_cloud_and_workloads(self):
  text=(ROOT/'modules/module-2/main.tf').read_text()
  for kind in ['oci_containerengine_cluster','oci_containerengine_node_pool','oci_core_instance','kubernetes_deployment','kubernetes_service','oci_objectstorage_bucket','oci_objectstorage_preauthrequest','oci_identity_policy']:
   self.assertIn('resource "'+kind+'"',text)
 def test_all_attack_walkthroughs(self):
  self.assertEqual(len(list((ROOT/'attack-manuals/module-1').glob('*.md'))),7)
  self.assertEqual(len(list((ROOT/'attack-manuals/module-2').glob('*.md'))),4)
 def test_defence_guides(self):self.assertEqual(len(list((ROOT/'defence-manuals').glob('OCI *.md'))),8)
 def test_no_placeholder_function_image(self):
  text=(ROOT/'modules/module-1/main.tf').read_text();self.assertIn('var.frontend_image',text);self.assertIn('var.backend_image',text);self.assertNotIn('python-hello:latest',text)
 def test_real_frontend_publishing(self):
  text=(ROOT/'modules/module-1/main.tf').read_text();self.assertIn('fileset(local.frontend_build',text);self.assertIn('/react/{path*}',text)
 def test_both_application_sources(self):
  for path in ['modules/module-1/src/frontend/src/pages/Login.js','modules/module-1/src/backend/func.py','modules/module-2/src/src/login.php','modules/module-2/src/src/admin/reimbursement.php','modules/module-2/src/src/dump.sql']:
   self.assertTrue((ROOT/path).is_file(),path)
 def test_lifecycle_pairs(self):
  for name in ['drift','oci-remediate-imds','oci-remediate-events-rule','oci-remediate-password-policy','aws-drift','aws-remediate-detection','aws-remediate-password-policy']:
   first='flip' if name in ['drift','aws-drift'] else None
   self.assertTrue((ROOT/'ops'/(name+('-flip' if first else '')+'.sh')).exists())
   self.assertTrue((ROOT/'ops'/(name+'-revert.sh')).exists())
if __name__=='__main__':unittest.main()
