window.addEventListener("message", (event) => {
    const data = event.data;
  
    if (data.action === "show") {
      // 顯示整個介面
      document.getElementById("container").style.display = "block";
      updateProgress(0); // 預設進度 = 0%
    }
    else if (data.action === "hide") {
      // 隱藏介面
      document.getElementById("container").style.display = "none";
    }
    else if (data.action === "update") {
      // 更新進度 (0~100)
      let value = data.value || 0;
      updateProgress(value);
    }
  });
  
  /**
   * 更新進度條 (0~100), 並更新環狀進度與文字
   */
  function updateProgress(value) {
    const clampValue = Math.min(Math.max(value, 0), 100);
  
    // 1) 設置文字
    const progressText = document.getElementById("progress-text");
    progressText.textContent = clampValue + "%";
  
    // 2) 用 CSS 變數 --progress 代表「角度」(0~360)
    //    例： 50% => 180度,  100% => 360度
    const angle = (clampValue / 100) * 360;
    document.documentElement.style.setProperty('--progress', angle.toString());
  }
  