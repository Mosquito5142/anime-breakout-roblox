import sys
from PIL import Image
n=['OrangeReaper','SpinningCaptain','SpikyAngler','HauntedSwordsman','GoldenChampion','FrostfireProdigy']; D='tools/claude_runs/originality_batch3/'
for s in sys.argv[1:]:
    I=[Image.open(D+x+'_%s.jpg'%s) for x in n]; w=800; b=(0,int(I[0].height*.05),I[0].width,int(I[0].height*.9)); h=int((b[3]-b[1])*w/I[0].width); c=Image.new('RGB',(w*3,h*2))
    for i,x in enumerate(I): c.paste(x.crop(b).resize((w,h),Image.LANCZOS),(i%3*w,i//3*h))
    c.save(D+'_sheet_%s.jpg'%s,quality=92)
