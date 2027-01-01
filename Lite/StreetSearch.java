package vn.phoho.lite;

import android.app.Activity;
import android.app.AlertDialog;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ListView;
import java.text.Normalizer;
import java.util.Locale;
import java.util.regex.Pattern;

/** Tìm theo tên đường có hoặc không dấu. Không cần GPS, quyền mạng hay bàn phím riêng. */
final class StreetSearch {
    private static final Pattern MARKS=Pattern.compile("\\p{M}+");
    private static String fold(String s){
        return MARKS.matcher(Normalizer.normalize(s.trim().toLowerCase(Locale.ROOT),Normalizer.Form.NFD))
            .replaceAll("").replace('đ','d');
    }
    static void show(Activity activity,Journey trip){
        LinearLayout panel=new LinearLayout(activity);
        panel.setOrientation(LinearLayout.VERTICAL);
        EditText field=new EditText(activity);
        field.setHint("Tìm đường, ví dụ Hàng Đào");
        field.setSingleLine(true);
        panel.addView(field,new LinearLayout.LayoutParams(-1,-2));
        ListView list=new ListView(activity);
        panel.addView(list,new LinearLayout.LayoutParams(-1,0,1));
        int pad=(int)(16*activity.getResources().getDisplayMetrics().density);
        panel.setPadding(pad,pad,pad,0);
        AlertDialog dialog=new AlertDialog.Builder(activity).setView(panel).setNegativeButton("Đóng",null).create();
        ArrayAdapter<String> rows=new ArrayAdapter<>(activity,android.R.layout.simple_list_item_1);
        rows.setNotifyOnChange(false);list.setAdapter(rows);
        String[] names=trip.map.names;
        int[] ids=new int[40];
        class Results implements TextWatcher {
            String[] keys;
            void filter(){
                String text=fold(field.getText().toString());
                rows.clear();
                int n=0;
                if(keys!=null)for(int pass=0;pass<2&&n<ids.length;pass++){
                    for(int i=1;i<names.length&&n<ids.length;i++){
                        int offset=keys[i].indexOf(text);
                        if(pass==0?offset==0:offset>0){
                            ids[n++]=i;rows.add(names[i]);
                        }
                    }
                }
                rows.notifyDataSetChanged();rows.setNotifyOnChange(false);
                list.setSelection(0);
            }
            public void afterTextChanged(Editable e){filter();}
            public void beforeTextChanged(CharSequence s,int a,int b,int c){}
            public void onTextChanged(CharSequence s,int a,int b,int c){}
        }
        Results results=new Results();
        field.addTextChangedListener(results);
        list.setOnItemClickListener(new android.widget.AdapterView.OnItemClickListener(){
            public void onItemClick(android.widget.AdapterView<?> parent,android.view.View view,int k,long id){
                trip.street(ids[k]);dialog.dismiss();
            }
        });
        dialog.show();
        dialog.getWindow().setLayout(ViewGroup.LayoutParams.MATCH_PARENT,ViewGroup.LayoutParams.MATCH_PARENT);
        new Thread(new Runnable(){public void run(){
            String[] keys=new String[names.length];
            for(int i=1;i<names.length;i++)keys[i]=fold(names[i]);
            activity.runOnUiThread(new Runnable(){public void run(){
                if(dialog.isShowing()){results.keys=keys;results.filter();}
            }});
        }},"StreetIndex").start();
    }
}
