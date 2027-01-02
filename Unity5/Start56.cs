using UnityEngine;
// Cho phép nhấn Play ngay trong scene trống sau khi nhập gói.
public static class Start56 {
    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    public static void StartIfEmpty() {
        if (!Object.FindObjectOfType<PhoHo.PhoGame>())
            new GameObject("Pho Ho").AddComponent<PhoHo.PhoGame>();
    }
}
