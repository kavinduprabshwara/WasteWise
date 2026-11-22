// Trusted development setup only. Never include administrator credentials in the app.
const path=require('path');
const cli=process.env.FIREBASE_TOOLS_LIB || path.resolve(__dirname,'../work/tooling/firebase/node_modules/firebase-tools/lib');
const project='wastewise-3607f';
const email=process.argv[2] || 'nebulabloom2k25@gmail.com';
(async()=>{
 if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email))throw new Error('Enter a valid coordinator email address.');
 const {getGlobalDefaultAccount}=require(path.join(cli,'auth'));
 const {requireAuth}=require(path.join(cli,'requireAuth'));
 const {findUser}=require(path.join(cli,'gcp/auth'));
 const {Client}=require(path.join(cli,'apiv2'));
 const account=getGlobalDefaultAccount();
 if(!account)throw new Error('Sign in to the Firebase CLI as a project administrator first.');
 await requireAuth({project,...account});
 let user;
 try{user=await findUser(project,email);}catch(_){throw new Error('Create the resident account in WasteWise first, using this email, then complete its profile.');}
 if(user.email?.toLowerCase()!==email.toLowerCase())throw new Error('Account lookup did not match the requested email.');
 const client=new Client({urlPrefix:'https://firestore.googleapis.com',auth:true});
 const target='/v1/projects/'+project+'/databases/(default)/documents/profiles/'+user.uid;
 let profile;
 try{profile=(await client.get(target)).body;}catch(_){throw new Error('Sign in to WasteWise and save the account profile before assigning coordinator access.');}
 if(profile.fields.email.stringValue.toLowerCase()!==email.toLowerCase())throw new Error('Profile email does not match the authenticated account.');
 await client.patch(target+'?updateMask.fieldPaths=role&updateMask.fieldPaths=updatedAt',
   {fields:{role:{stringValue:'coordinator'},updatedAt:{timestampValue:new Date().toISOString()}}});
 console.log(JSON.stringify({project,email,role:'coordinator',ready:true}));
})().catch(error=>{console.error(error.message);process.exitCode=1;});
