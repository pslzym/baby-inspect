# AI模型占位符目录
#
# 请将实际的TensorFlow Lite模型文件放入对应目录：
#
# 哭声检测模型:
# assets/models/crying/crying_model.tflite
# 
# 姿态检测模型:
# assets/models/pose/pose_model.tflite
# 
# 睡眠监测模型:
# assets/models/sleep/sleep_model.tflite
#
# 模型要求:
# - 格式: TensorFlow Lite (.tflite)
# - 输入尺寸: 根据性能和精度需求选择
#   - 哭声检测: 音频特征向量 (如 1x40x1)
#   - 姿态检测: 图像 (如 192x192x3)
#   - 睡眠监测: 图像 (如 224x224x3)
# - 输出: 分类概率或检测框