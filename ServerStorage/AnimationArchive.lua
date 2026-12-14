local result={}
for k,v in require(script.Parent:WaitForChild("ArchivePart1")) do result[k]=v end
for k,v in require(script.Parent:WaitForChild("ArchivePart2")) do result[k]=v end
for k,v in require(script.Parent:WaitForChild("ArchivePart3")) do result[k]=v end
for k,v in require(script.Parent:WaitForChild("ArchivePart4")) do result[k]=v end
return result
