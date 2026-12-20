import glob,json,os,re,html,urllib.request as ur,concurrent.futures as cf
from pathlib import Path
os.chdir('C:/agentfolders/DevOps')
p=Path(os.environ['TEMP'])/'opencode'/'scan19-2157'
p.mkdir(parents=True,exist_ok=True)
w={}
for f in sorted(glob.glob('reports/jobagent*json')):
 if f.endswith('19.json'):continue
 d=json.load(open(f,encoding='utf-8-sig'))
 for k in ['excluded','watchlist_recheck','roles']:
  for r in d.get(k,[]):w[r['link']]=r
def get(pair):
 n,u=pair
 try:
  with ur.urlopen(ur.Request(u,headers={'User-Agent':'Mozilla/5.0'}),timeout=18) as r:
   a=r.read().decode('utf8','replace');(p/n).write_text(a,encoding='utf8')
   return n,len(a),r.url
 except Exception as e:return n,0,str(e)
def pull(m):
 with cf.ThreadPoolExecutor(10) as ex:
  for n,l,s in ex.map(get,m.items()):print(n,l,s[:65] if not l or s!=m[n] else '')
def read(n):return (p/n).read_text(encoding='utf8') if (p/n).exists() else ''
def text(a):return ' '.join(html.unescape(re.sub('<[^>]+>',' ',re.sub(r'(?is)<(script|style).*?</\1>','',a))).split())
A={k:'https://'+v+'/search/?q=DevOps' for k,v in zip('Nedbank Discovery Sanlam Capitec Vodacom'.split(),['jobs.nedbank.co.za','careers.discovery.co.za','careers.sanlamcloud.co.za','careers.capitecbank.co.za','careers.vodafone.com'])}
A.update(StandardBank='https://api.smartrecruiters.com/v1/companies/StandardBankGroup/postings?limit=100',BBD='https://bbdsoftware.com/careers/',Entelect='https://entelect.co.za/careers/')
for k in ['canonical','gitlab','grafanalabs','remotecom']:A[k]=f'https://boards-api.greenhouse.io/v1/boards/{k}/jobs'
for k in ['vClusterLabs','supabase','deel','bjakcareer']:A[k]=f'https://api.ashbyhq.com/posting-api/job-board/{k}'
for k in ['CollectlyInc','rackspace']:A[k]=f'https://api.lever.co/v0/postings/{k}?mode=json'
B=dict(RandSwitch='https://jobs.randswitch.com/',Pnet='https://www.pnet.co.za/jobs/devops-engineer/in-gauteng',CareerJunction='https://www.careerjunction.co.za/jobs/devops-engineer/gauteng',EUremote='https://euremotejobs.com/remote-jobs/devops/')
C=dict(RemoteOK='https://remoteok.com/api',Jobicy='https://jobicy.com/api/v2/remote-jobs?count=50&geo=emea&industry=dev',Nomads='https://www.workingnomads.com/api/exposed_jobs/')
D=dict(Arc='https://arc.dev/remote-jobs',Braintrust='https://www.usebraintrust.com/jobs')
if __name__=='__main__':
 for m in [A,B,C,D]:pull(m)
