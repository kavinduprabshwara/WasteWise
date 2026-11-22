const path=require('path');
const fs=require('fs');
const assert=require('node:assert/strict');
const {createRequire}=require('module');
let deps=require;
try{require.resolve('@firebase/rules-unit-testing');}catch(_){deps=createRequire(path.resolve(__dirname,'../../work/qa/package.json'));}
const {initializeTestEnvironment,assertSucceeds,assertFails}=deps('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,getDocs,collection,query,where,updateDoc,writeBatch,serverTimestamp,Timestamp,setLogLevel}=deps('firebase/firestore');
setLogLevel('silent');
const projectId='demo-wastewise';
let env,sequence=0,passed=0;
const tomorrow=Timestamp.fromMillis(Date.now()+86400000);
const users={r1:{name:'Resident One',role:'resident'},r2:{name:'Resident Two',role:'resident'},c1:{name:'Collector One',role:'collector'},c2:{name:'Collector Two',role:'collector'},coord:{name:'Coordinator',role:'coordinator'},centre:{name:'Centre Staff',role:'centre'}};
const account=id=>({id,...users[id]});
const db=id=>env.authenticatedContext(id,{email:id+'@example.com'}).firestore();
const request=(id)=>({residentId:id,residentName:users[id].name,phone:'0771234567',address:'12 Test Road',area:'galle',latitude:null,longitude:null,
 materials:['plastic','paper'],bags:2,preferredDate:tomorrow,notes:'',photo:'',status:'requested',confirmedDate:null,collectorId:null,collectorName:null,tripId:null,
 missedReason:'',collectedAt:null,receivedAt:null,weights:{plastic:0,paper:0,cardboard:0},createdAt:serverTimestamp(),updatedAt:serverTimestamp()});
function create(database,id,owner,overrides={}){
 const event='event-'+(++sequence),batch=writeBatch(database),data={...request(owner),...overrides,lastEventId:event};
 batch.set(doc(database,'requests',id),data);
 batch.set(doc(database,'requests',id,'events',event),{actorId:owner,actorName:users[owner].name,role:users[owner].role,status:data.status,note:'Created',at:serverTimestamp()});
 return batch.commit();
}
function change(database,id,actor,fields,receipt){
 const event='event-'+(++sequence),batch=writeBatch(database);
 batch.update(doc(database,'requests',id),{...fields,updatedAt:serverTimestamp(),lastEventId:event});
 batch.set(doc(database,'requests',id,'events',event),{actorId:actor,actorName:users[actor].name,role:users[actor].role,status:fields.status,note:'Workflow update',at:serverTimestamp()});
 if(receipt)batch.set(doc(database,'receipts',id),receipt);
 return batch.commit();
}
const scheduleFields={status:'scheduled',tripId:'trip1',collectorId:'c1',collectorName:users.c1.name,confirmedDate:tomorrow,missedReason:''};
const collectFields={status:'collected',collectedAt:serverTimestamp(),missedReason:''};
function receive(database,id,actor,weights={plastic:2.5,paper:1,cardboard:0}){
 return change(database,id,actor,{status:'received',weights,receivedAt:serverTimestamp()},
  {requestId:id,residentId:'r1',area:'galle',weights,receivedBy:actor,receivedAt:serverTimestamp()});
}
function automaticCreate(id,{collector='c1',area='fort',date=tomorrow,preferred=tomorrow,plan=true,trip=true,slot,collectorName,owner='r1'}={}){
 const slotId=slot||area+'__'+date.toMillis();
 const name=collectorName||users[collector].name,database=db('r1'),batch=writeBatch(database),event='auto-'+(++sequence);
 if(trip)batch.set(doc(database,'trips',slotId),{name:'Automatic area trip',area,date,collectorId:collector,collectorName:name,createdBy:'r1',createdAt:serverTimestamp()});
 if(plan)batch.set(doc(database,'automaticPlans',slotId),{area,date,collectorId:collector,collectorName:name,firstRequestId:id,createdAt:serverTimestamp()});
 batch.set(doc(database,'requests',id),{...request(owner),area,preferredDate:preferred,status:'scheduled',tripId:slotId,confirmedDate:date,collectorId:collector,collectorName:name,lastEventId:event});
 batch.set(doc(database,'requests',id,'events',event),{actorId:'r1',actorName:users.r1.name,role:'resident',status:'scheduled',note:'Submitted and automatically scheduled.',at:serverTimestamp()});
 return batch.commit();
}
async function test(name,fn){await fn();passed++;console.log('PASS '+name);}

(async()=>{
 env=await initializeTestEnvironment({projectId,firestore:{host:'127.0.0.1',port:8080,rules:fs.readFileSync(path.resolve(__dirname,'../../firestore.rules'),'utf8')}});
 await env.clearFirestore();
 await env.withSecurityRulesDisabled(async ctx=>{
  for(const [id,user] of Object.entries(users))await setDoc(doc(ctx.firestore(),'profiles',id),{...user,email:id+'@example.com',phone:'0771234567',address:'Test address',area:'galle',latitude:null,longitude:null,createdAt:Timestamp.now(),updatedAt:Timestamp.now()});
 });
 await test('public registration cannot select any staff dashboard',async()=>{
  for(const role of ['collector','coordinator','centre']){
   const id='forged-'+role;const database=env.authenticatedContext(id,{email:id+'@example.com'}).firestore();
   await assertFails(setDoc(doc(database,'profiles',id),{name:'Forged Staff',email:id+'@example.com',phone:'0771234567',address:'Test address',area:'galle',latitude:null,longitude:null,role,createdAt:serverTimestamp(),updatedAt:serverTimestamp()}));
  }
 });
 await test('coordinator can provision known staff but not another coordinator',async()=>{
  for(const role of ['collector','centre']){
   const id='provisioned-'+role;
   await assertSucceeds(setDoc(doc(db('coord'),'profiles',id),{name:'Known Staff',email:id+'@example.com',phone:'0771234567',address:'',area:'galle',latitude:null,longitude:null,role,createdAt:serverTimestamp(),updatedAt:serverTimestamp()}));
  }
  await assertFails(setDoc(doc(db('r1'),'profiles','fake-driver'),{name:'Fake Driver',email:'fake@example.com',phone:'0771234567',address:'Test address',area:'galle',latitude:null,longitude:null,role:'collector',createdAt:serverTimestamp(),updatedAt:serverTimestamp()}));
 });
 await test('resident creates an audited Requested pickup',()=>assertSucceeds(create(db('r1'),'first','r1')));
 await test('anonymous access is denied',()=>assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),'requests','first'))));
 await test('owner reads own request but another resident cannot',async()=>{
  await assertSucceeds(getDoc(doc(db('r1'),'requests','first')));
  await assertFails(getDoc(doc(db('r2'),'requests','first')));
 });
 await test('queries require the resident ownership filter',async()=>{
  await assertFails(getDocs(collection(db('r1'),'requests')));
  await assertSucceeds(getDocs(query(collection(db('r1'),'requests'),where('residentId','==','r1'))));
 });
 await test('residents cannot read other profiles or grant themselves roles',async()=>{
  await assertFails(getDoc(doc(db('r1'),'profiles','r2')));
  await assertFails(updateDoc(doc(db('r1'),'profiles','r1'),{role:'coordinator',updatedAt:serverTimestamp()}));
 });
 await test('request owner, status and quantities cannot be forged',async()=>{
  await assertFails(create(db('r2'),'forged-owner','r1'));
  await assertFails(create(db('r1'),'forged-status','r1',{status:'received'}));
  await assertFails(create(db('r1'),'bad-bags','r1',{bags:11}));
  await assertFails(create(db('r1'),'bad-material','r1',{materials:['metal']}));
  await assertFails(create(db('r1'),'duplicate-material','r1',{materials:['paper','paper']}));
  await assertFails(create(db('r1'),'oversized-photo','r1',{photo:'x'.repeat(280001)}));
 });
 await test('invalid map coordinates and past dates are rejected',async()=>{
  await assertFails(create(db('r1'),'bad-location','r1',{latitude:100,longitude:80}));
  await assertFails(create(db('r1'),'bad-date','r1',{preferredDate:Timestamp.fromMillis(Date.now()-3*86400000)}));
 });
 await test('requests cannot bypass immutable audit events',()=>assertFails(setDoc(doc(db('r1'),'requests','no-audit'),{...request('r1'),lastEventId:'absent'})));
 await test('residents cannot schedule themselves',()=>assertFails(change(db('r1'),'first','r1',scheduleFields)));
 await test('coordinator creates a trip using an actual collector',async()=>{
  const trip={name:'Galle morning',area:'galle',date:tomorrow,collectorId:'c1',collectorName:users.c1.name,createdBy:'coord',createdAt:serverTimestamp()};
  await assertSucceeds(setDoc(doc(db('coord'),'trips','trip1'),trip));
  await assertFails(setDoc(doc(db('coord'),'trips','bad-trip'),{...trip,collectorId:'r2'}));
  await assertFails(setDoc(doc(db('r1'),'trips','resident-trip'),{...trip,createdBy:'r1'}));
 });
 await test('coordinator schedules and assigns the matching-area trip',()=>assertSucceeds(change(db('coord'),'first','coord',scheduleFields)));
 await test('collector can read only assigned requests and trips',async()=>{
  await assertSucceeds(getDoc(doc(db('c1'),'requests','first')));
  await assertFails(getDoc(doc(db('c2'),'requests','first')));
  await assertSucceeds(getDocs(query(collection(db('c1'),'requests'),where('collectorId','==','c1'))));
  await assertFails(getDocs(collection(db('c1'),'requests')));
  await assertSucceeds(getDocs(query(collection(db('c1'),'trips'),where('collectorId','==','c1'))));
 });
 await test('wrong collector cannot complete and no collector can alter resident data',async()=>{
  await assertFails(change(db('c2'),'first','c2',collectFields));
  await assertFails(change(db('c1'),'first','c1',{...collectFields,address:'Changed address'}));
 });
 await test('centre cannot receive a pickup before collection',()=>assertFails(receive(db('centre'),'first','centre')));
 await test('assigned collector records actual collection',()=>assertSucceeds(change(db('c1'),'first','c1',collectFields)));
 await test('centre query sees only collected and received pickups',async()=>{
  await assertSucceeds(getDocs(query(collection(db('centre'),'requests'),where('status','in',['collected','received']))));
  await assertFails(getDocs(collection(db('centre'),'requests')));
 });
 await test('zero, negative and unrequested material weights are rejected',async()=>{
  await assertFails(receive(db('centre'),'first','centre',{plastic:0,paper:0,cardboard:0}));
  await assertFails(receive(db('centre'),'first','centre',{plastic:-1,paper:1,cardboard:0}));
  await assertFails(receive(db('centre'),'first','centre',{plastic:1,paper:1,cardboard:1}));
 });
 await test('receipt requires a matching atomic receipt record',()=>assertFails(change(db('centre'),'first','centre',{status:'received',weights:{plastic:2,paper:0,cardboard:0},receivedAt:serverTimestamp()})));
 await test('centre records measured receipt once with a traceable event',async()=>{
  await assertSucceeds(receive(db('centre'),'first','centre'));
  await assertFails(receive(db('centre'),'first','centre'));
  const result=await getDoc(doc(db('r1'),'requests','first'));
  assert.equal(result.data().status,'received');assert.equal(result.data().weights.plastic,2.5);
  const history=await getDocs(collection(db('r1'),'requests','first','events'));assert.equal(history.size,4);
  await assertSucceeds(getDoc(doc(db('r1'),'receipts','first')));
  await assertFails(getDoc(doc(db('r2'),'receipts','first')));
 });
 await test('missed pickup requires a reason and remains open for rescheduling',async()=>{
  await create(db('r1'),'missed-flow','r1');
  await change(db('coord'),'missed-flow','coord',scheduleFields);
  await assertFails(change(db('c1'),'missed-flow','c1',{status:'missed',collectedAt:null,missedReason:''}));
  await assertSucceeds(change(db('c1'),'missed-flow','c1',{status:'missed',collectedAt:null,missedReason:'Resident unavailable'}));
  await assertSucceeds(change(db('coord'),'missed-flow','coord',scheduleFields));
  await assertSucceeds(change(db('c1'),'missed-flow','c1',collectFields));
  await assertSucceeds(receive(db('coord'),'missed-flow','coord'));
 });
 await test('only coordinator can grant worker roles; coordinator cannot self-demote',async()=>{
  await assertFails(updateDoc(doc(db('r2'),'profiles','r2'),{role:'collector',updatedAt:serverTimestamp()}));
  await assertSucceeds(updateDoc(doc(db('coord'),'profiles','r2'),{role:'collector',updatedAt:serverTimestamp()}));
  await assertFails(updateDoc(doc(db('coord'),'profiles','coord'),{role:'resident',updatedAt:serverTimestamp()}));
 });
 await test('only coordinator publishes the minimal collector roster',async()=>{
  for(const id of ['c1','c2'])await assertSucceeds(setDoc(doc(db('coord'),'collectorRoster',id),{name:users[id].name,active:true,updatedAt:serverTimestamp()}));
  await assertFails(setDoc(doc(db('r1'),'collectorRoster','r1'),{name:users.r1.name,active:true,updatedAt:serverTimestamp()}));
  await assertFails(setDoc(doc(db('coord'),'collectorRoster','centre'),{name:users.centre.name,active:true,updatedAt:serverTimestamp()}));
  const roster=await getDoc(doc(db('r1'),'collectorRoster','c1'));
  assert.deepEqual(Object.keys(roster.data()).sort(),['active','name','updatedAt']);
 });
 await test('resident auto confirms only an atomically linked trip and plan',async()=>{
  await assertSucceeds(automaticCreate('auto-first'));
  const saved=(await getDoc(doc(db('r1'),'requests','auto-first'))).data();
  assert.equal(saved.status,'scheduled');assert.equal(saved.collectorId,'c1');
  assert.equal(saved.confirmedDate.toMillis(),tomorrow.toMillis());
  await assertFails(automaticCreate('auto-no-plan',{area:'missing-plan',plan:false}));
  await assertFails(automaticCreate('auto-no-trip',{area:'missing-trip',trip:false}));
 });
 await test('same-area requests reuse the existing public plan without reading private trips',async()=>{
  await assertSucceeds(automaticCreate('auto-second',{plan:false,trip:false}));
  await assertSucceeds(getDoc(doc(db('r1'),'automaticPlans','fort__'+tomorrow.toMillis())));
  await assertFails(getDoc(doc(db('r1'),'trips','fort__'+tomorrow.toMillis())));
 });
 await test('forged collector, name, area, owner and plan identifiers are rejected',async()=>{
  await assertFails(automaticCreate('auto-bad-role',{area:'bad-role',collector:'centre'}));
  await assertFails(automaticCreate('auto-bad-name',{area:'bad-name',collectorName:'Forged collector'}));
  await assertFails(automaticCreate('auto-bad-id',{area:'bad-id',slot:'arbitrary-trip'}));
  await assertFails(automaticCreate('auto-bad-owner',{area:'bad-owner',owner:'r2'}));
  await assertFails(automaticCreate('auto-wrong-area',{area:'elsewhere',slot:'fort__'+tomorrow.toMillis(),trip:false,plan:false}));
 });
 await test('automatic confirmation cannot jump outside the next three days',async()=>{
  const later=Timestamp.fromMillis(tomorrow.toMillis()+4*86400000);
  await assertFails(automaticCreate('auto-too-late',{area:'late',date:later,preferred:tomorrow}));
 });
 await test('coordinator can publish a manual trip for nearby-date automatic reuse',async()=>{
  const date=Timestamp.fromMillis(tomorrow.toMillis()+86400000),area='manual-area',slot=area+'__'+date.toMillis()+'__c2',database=db('coord'),batch=writeBatch(database);
  batch.set(doc(database,'trips',slot),{name:'Manual area trip',area,date,collectorId:'c2',collectorName:users.c2.name,createdBy:'coord',createdAt:serverTimestamp()});
  batch.set(doc(database,'automaticPlans',slot),{area,date,collectorId:'c2',collectorName:users.c2.name,firstRequestId:null,createdAt:serverTimestamp()});
  await assertSucceeds(batch.commit());
  await assertSucceeds(automaticCreate('auto-nearby',{area,date,preferred:tomorrow,slot,collector:'c2',trip:false,plan:false}));
 });
 await test('auto scheduled requests still require the assigned collector and measured centre receipt',async()=>{
  await assertFails(change(db('c2'),'auto-first','c2',collectFields));
  await assertSucceeds(change(db('c1'),'auto-first','c1',collectFields));
  const weights={plastic:2.5,paper:1.25,cardboard:0};
  await assertSucceeds(change(db('centre'),'auto-first','centre',{status:'received',weights,receivedAt:serverTimestamp()},
    {requestId:'auto-first',residentId:'r1',area:'fort',weights,receivedBy:'centre',receivedAt:serverTimestamp()}));
 });
 await test('coordinator can override an automatic assignment while resident cannot',async()=>{
  const slot='manual-area__'+(tomorrow.toMillis()+86400000)+'__c2';
  await assertFails(change(db('r1'),'auto-second','r1',{...scheduleFields,tripId:slot}));
  const date=Timestamp.fromMillis(tomorrow.toMillis()+86400000),trip='manual-fort',database=db('coord'),batch=writeBatch(database);
  batch.set(doc(database,'trips',trip),{name:'Override trip',area:'fort',date,collectorId:'c2',collectorName:users.c2.name,createdBy:'coord',createdAt:serverTimestamp()});await batch.commit();
  await assertSucceeds(change(db('coord'),'auto-second','coord',{...scheduleFields,tripId:trip,collectorId:'c2',collectorName:users.c2.name,confirmedDate:date}));
 });
 console.log(JSON.stringify({passed,projectId,liveProjectTouched:false}));
})().catch(error=>{console.error(error);process.exitCode=1;}).finally(async()=>{if(env)await env.cleanup();});
