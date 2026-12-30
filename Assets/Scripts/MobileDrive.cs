using UnityEngine;

namespace PhoHo
{
    public sealed partial class PhoGame
    {
        float steer, drive;
        Actor lastDriven;

        void Drive(float dt, Vector2 axis)
        {
            if(lastDriven!=active) { steer=drive=0; lastDriven=active; }
            float x=Mathf.Abs(axis.x)<.07f ? 0 : axis.x;
            float y=Mathf.Abs(axis.y)<.075f ? 0 : axis.y;
            steer=Mathf.Lerp(steer,x,1-Mathf.Exp(-dt*12));
            drive=Mathf.MoveTowards(drive,y,dt*(y==0?10:6));
            float top=23,turnRate=1.86f,power=9;
            if(active.bike)
            {
                switch(active.title)
                {
                    case "Cub 50":top=12;turnRate=2.9f;power=7;break;
                    case "Wave Alpha":top=18;turnRate=2.5f;power=9;break;
                    case "Exciter":top=23;turnRate=2.3f;power=12;break;
                    case "Air Blade":top=20;turnRate=2.15f;power=11;break;
                    default:top=16;turnRate=2.65f;power=8;break;
                }
                if(story.tuned){top+=3;power+=2;}
            }
            float drag=Mathf.Abs(drive)<.1f?.86f:.32f;
            float accel=drive*(drive*speed<0?17:power)-speed*drag;
            if(brake)drive=0;
            speed=brake?Mathf.MoveTowards(speed,0,dt*27):Mathf.Clamp(speed+accel*dt,-7,top);
            float stability=1-.28f*Mathf.Clamp01(Mathf.Abs(speed)/top);
            active.heading+=steer*Mathf.Clamp(speed/3,-1,1)*dt*turnRate*stability;
        }
    }
}
