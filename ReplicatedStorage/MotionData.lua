local result={}
for k,v in require(script.Parent:WaitForChild("MotionPart1")) do result[k]=v end
for k,v in require(script.Parent:WaitForChild("MotionPart2")) do result[k]=v end
for k,v in require(script.Parent:WaitForChild("MotionPart3")) do result[k]=v end
for k,v in require(script.Parent:WaitForChild("MotionPart4")) do result[k]=v end
return result
