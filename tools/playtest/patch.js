// 임시판 main.gd를 읽어 실험용 main을 만든다(원본은 안 고침). 모드는 PL_MODE로 고름.
const fs=require('fs');let s=fs.readFileSync(process.argv[2]+'/main.gd','utf8').replace(/\r\n/g,'\n');
const r=(a,b)=>{const n=s.split(a).length-1;if(n!==1)throw new Error(n+' × '+a);s=s.replace(a,()=>b)};
r('static func party_success(ms: Array, j: Dictionary) -> float:\n\tif is_trade(j):\n\t\treturn 1.0\n\tif ms.is_empty():\n\t\treturn 0.0\n',
  'static func party_success(ms: Array, j: Dictionary) -> float:\n\tif is_trade(j):\n\t\treturn 1.0\n\tif ms.is_empty():\n\t\treturn 0.0\n\tif tb_on():\n\t\treturn tb_rate(ms, j["monster"])\n');
r('\t\tj["win"] = randf() >= party_death_risk(ms, j, j.get("supply", ""))\n',
  '\t\tif tb_on():\n\t\t\tvar f := tb_run(ms, j["monster"])\n\t\t\tj["win"] = f["kills"] > 0\n\t\t\tj["kills"] = f["kills"]\n\t\t\tj["raid"] = f["left"]\n\t\t\treturn j["win"]\n\t\tj["win"] = randf() >= party_death_risk(ms, j, j.get("supply", ""))\n');
r('\tif not roll_win(j):\n\t\tfor mm in ms:\n','\tif tb_raid() and (mdef(j["monster"]).get("deep", false) or TBM == "gate" and mdef(j["monster"]).get("mid", false)):\n\t\ttb_left[j["monster"]] = 1.0 if roll_win(j) else maxf(0.05, float(j.get("raid", 1.0)))\n\t\ttb_cache.clear()\n\tif not roll_win(j):\n\t\tfor mm in ms:\n');
r('\t\tgot_loot = _offer_loot(j["monster"])\n','\t\tgot_loot = _offer_loot(j["monster"])\n\t\tfor _k in int(j.get("kills", 1)) - 1:\n\t\t\t_add_progress(job_region(j))\n\t\t\t_offer_loot(j["monster"])\n\t\t\tfor mm in ms:\n\t\t\t\tmm["exp"] += JOB_LEN\n');
r('\t\t_add_progress(job_region(j))\n\t\ttoday','\t\t_add_progress(job_region(j))\n\t\ttb_gate(j["monster"])\n\t\ttoday');
fs.writeFileSync(process.argv[3],s+'\n'+fs.readFileSync(__dirname+'/turn.gd','utf8')+'\n'+fs.readFileSync(__dirname+'/play.gd','utf8'));
