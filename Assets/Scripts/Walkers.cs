using UnityEngine;

namespace PhoHo
{
    public sealed partial class PhoGame
    {
        Transform[] walkers;
        float elapsed;
        Story story;
        int saved;

        Vector3 Destination => new Vector3(story.targetX(),0,story.targetZ());
        bool StoryWall(float x,float z,float r,bool camera) => Wall(new Vector3(x,0,z),r,camera);
        void ClearStoryInput()
        {
            stick=Vector2.zero;
            padId=lookId=-1;
            use=brake=false;
        }

        void RestartStory()
        {
            active=hero;
            hero.Position=new Vector3(-58.12f,.045f,-26);
            hero.heading=orbit=speed=0;
            score=0;
            story.revision++;
        }

        void SaveStory()
        {
            if(story==null || story.revision==saved)return;
            saved=story.revision;
            PlayerPrefs.SetInt("chapter",story.timed()?2:story.chapter);
            PlayerPrefs.SetInt("wallet",story.cash);
            PlayerPrefs.SetInt("ending",story.ending);
            PlayerPrefs.SetInt("tuned",story.tuned?1:0);
            PlayerPrefs.SetInt("racing",story.racing?1:0);
            PlayerPrefs.SetInt("score",score);
            PlayerPrefs.Save();
        }

        void SpawnWalkers()
        {
            story=new Story(this){
                chapter=PlayerPrefs.GetInt("chapter",0),
                cash=PlayerPrefs.GetInt("wallet",60),
                ending=PlayerPrefs.GetInt("ending",0),
                tuned=PlayerPrefs.GetInt("tuned",0)!=0,
                racing=PlayerPrefs.GetInt("racing",0)!=0,
                count=lowMemory?6:8
            };
            if(story.chapter==8)story.racing=true;
            score=PlayerPrefs.GetInt("score",0);
            story.placeWalkers();
            walkers = new Transform[9];
            for(int i=0;i<walkers.Length;i++)
            {
                var npc=Instantiate(hero.root,transform);
                npc.localScale=Vector3.one*(.92f+.03f*(i%4));
                npc.name=i==8?"Tuần tra":Story.PEOPLE[i];
                walkers[i]=npc;
            }
        }

        void StreetLife(float dt)
        {
            elapsed+=dt;
            story.tick(dt);
            SaveStory();
            marker.position=Destination;
            marker.localScale=Vector3.one*(story.contact()<0?1:.48f);
            for(int i=0;i<walkers.Length;i++)
            {
                Transform npc=walkers[i];
                bool police=i==8;
                if((!police&&i>=story.count)||(police&&story.wanted<=0)){npc.gameObject.SetActive(false);continue;}
                npc.position=police?new Vector3(story.policeX,.05f,story.policeZ):
                    new Vector3(story.px[i],.05f,story.pz[i]);
                npc.rotation=Quaternion.Euler(0,(police?story.policeA:story.angle[i])*Mathf.Rad2Deg,0);
                bool visible=(npc.position-active.Position).sqrMagnitude<(lowMemory ? 28*28 : 68*68);
                if(npc.gameObject.activeSelf!=visible) npc.gameObject.SetActive(visible);
                if(!visible||i<4)continue;
                foreach(Transform part in npc)
                {
                    if(part.localPosition.y<.2f)continue;
                    float angle=26*Mathf.Sin(elapsed*(police?14:6))*Mathf.Sign(part.localPosition.x);
                    part.localRotation=Quaternion.Euler(part.localPosition.y<1?-angle:angle,0,0);
                }
            }
        }
    }
}
