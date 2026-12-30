using UnityEngine;
namespace PhoHo
{
    public sealed partial class PhoGame
    {
        int cameraMode;
        float cameraZoom=1,cameraLift,distanceNow,angleNow;
        Actor tracking;
        Rect LensButton => new Rect(W-70,85,44,44);
        void SwitchCamera(){
            cameraMode=(cameraMode+1)%3;
            Hint(cameraMode==0?"Góc theo sau":cameraMode==1?"Góc gần":"Góc toàn cảnh",1.5f);
        }
        void Follow()
        {
            float dt=Mathf.Min(.07f,Time.deltaTime);
            float k=1-Mathf.Exp(-7*dt);
            cameraZoom=Mathf.Lerp(cameraZoom,cameraMode==0?1:cameraMode==1?.72f:1.36f,k);
            cameraLift=Mathf.Lerp(cameraLift,cameraMode==0?0:cameraMode==1?-.37f:2.9f,k);
            float angle=(active.heading+orbit)*Mathf.Rad2Deg;
            bool changed=tracking!=active;
            tracking=active;
            angleNow=changed?angle:Mathf.LerpAngle(angleNow,angle,1-Mathf.Exp(-dt*(lookId==-1?9:21)));
            Vector3 dir=Forward(angleNow*Mathf.Deg2Rad);
            float d=(Walking?5.45f:active.bike?6.4f:8.45f)*cameraZoom,free=d;
            for(float i=.5f;i<d;i+=.28f)
                if(Wall(active.Position-dir*i,.45f,true)){free=Mathf.Max(.4f,i-.28f);break;}
            // Pull in immediately near walls, ease the camera back out on open streets.
            distanceNow=changed?free:Mathf.Min(free,Mathf.Lerp(distanceNow,free,k));
            float height=(Walking?2.63f:active.bike?2.95f:3.86f)+tilt+cameraLift+(d-distanceNow)*.22f;
            view.transform.position=active.Position-dir*distanceNow+Vector3.up*height;
            view.transform.LookAt(active.Position+dir*2+Vector3.up*(Walking?1.19f:1.36f));
        }
    }
}
