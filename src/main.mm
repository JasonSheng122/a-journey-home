// Offline Metal renderer. Run from the project root. The output is raw 10-bit P010.
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#import <CoreGraphics/CoreGraphics.h>
#import <ImageIO/ImageIO.h>
#import <CoreText/CoreText.h>
#include <algorithm>
#include <vector>
#include <string>
#include <fstream>
#include <chrono>
#include <random>
#include <cmath>
using namespace std;
using Texture = id<MTLTexture>;
static id<MTLDevice> device;
static id<MTLCommandQueue> queueGPU;
static int W,H;
static const int fps = 24;
static void check(bool ok, NSString *msg) {
    if (!ok) {fprintf(stderr,"%s\n",msg.UTF8String);exit(1);}
}
static Texture makeTex(MTLPixelFormat format, int w, int h, bool mip, bool rw=false) {
    auto d=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:format width:w height:h mipmapped:mip];
    d.storageMode=rw ? MTLStorageModePrivate : MTLStorageModeShared;
    d.usage=rw ? MTLTextureUsageShaderRead|MTLTextureUsageShaderWrite : MTLTextureUsageShaderRead;
    Texture t=[device newTextureWithDescriptor:d]; check(t!=nil,@"Texture allocation failed"); return t;
}
static void mipmap(Texture t) {
    auto cb=[queueGPU commandBuffer]; auto bl=[cb blitCommandEncoder];
    [bl generateMipmapsForTexture:t]; [bl endEncoding]; [cb commit]; [cb waitUntilCompleted];
    check(!cb.error,cb.error.description);
}
static Texture loadPhoto(NSString *path, int maxW) {
    NSURL *url=[NSURL fileURLWithPath:path];
    CGImageSourceRef s=CGImageSourceCreateWithURL((__bridge CFURLRef)url,NULL);
    if(!s && getenv("DRAFT")) {
        fprintf(stderr,"DRAFT placeholder for %s\n",path.UTF8String);
        auto tmp=makeTex(MTLPixelFormatRGBA8Unorm,1,1,false);
        uint32_t gray=0xff484848;[tmp replaceRegion:MTLRegionMake2D(0,0,1,1) mipmapLevel:0 withBytes:&gray bytesPerRow:4];return tmp;
    }
    check(s!=nullptr,path);
    NSDictionary *opts=@{(id)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
         (id)kCGImageSourceThumbnailMaxPixelSize:@(maxW),(id)kCGImageSourceShouldAllowFloat:@YES};
    auto img=CGImageSourceCreateThumbnailAtIndex(s,0,(__bridge CFDictionaryRef)opts);CFRelease(s);
    check(img!=nullptr,path);
    int w=(int)CGImageGetWidth(img),h=(int)CGImageGetHeight(img);
    vector<uint8_t> pixels(w*h*4);
    auto color=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    auto ctx=CGBitmapContextCreate(pixels.data(),w,h,8,w*4,color,kCGBitmapByteOrder32Big|kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(ctx,CGRectMake(0,0,w,h),img);
    CGContextRelease(ctx); CGColorSpaceRelease(color); CGImageRelease(img);
    auto t=makeTex(MTLPixelFormatRGBA8Unorm,w,h,true);
    [t replaceRegion:MTLRegionMake2D(0,0,w,h) mipmapLevel:0 withBytes:pixels.data() bytesPerRow:w*4];
    t.label=path; mipmap(t);
    fprintf(stderr,"%s %d x %d\n",path.UTF8String,w,h); return t;
}
static Texture noiseVolume() {
    auto d=[MTLTextureDescriptor new]; d.textureType=MTLTextureType3D; d.pixelFormat=MTLPixelFormatR8Unorm;
    int n=128; d.width=n;d.height=n;d.depth=n;d.storageMode=MTLStorageModeShared; d.usage=MTLTextureUsageShaderRead;
    Texture tex=[device newTextureWithDescriptor:d];vector<uint8_t> raw(n*n*n);
    mt19937 rng(138001);for(auto &c:raw)c=rng()>>24;
    [tex replaceRegion:MTLRegionMake3D(0,0,0,n,n,n) mipmapLevel:0 slice:0 withBytes:raw.data() bytesPerRow:n bytesPerImage:n*n];return tex;
}
// All type is rendered from installed system fonts. Coordinates measured in film heights.
static Texture typeAtlas(){
    int w=3840,h=3200;
    vector<uint8_t> bytes(w*h);
    auto color=CGColorSpaceCreateDeviceGray();
    auto c=CGBitmapContextCreate(bytes.data(),w,h,8,w,color,kCGImageAlphaNone);
    CGContextSetGrayFillColor(c,1,1);
    auto draw=[&](NSString *str,NSString *face,float points,float tracking,float x,float y){
        auto font=CTFontCreateWithName((__bridge CFStringRef)face,points,NULL);
        NSAttributedString *title=[[NSAttributedString alloc]initWithString:str attributes:@{
            (__bridge NSString *)kCTFontAttributeName:(__bridge id)font,(__bridge NSString*)kCTKernAttributeName:@(tracking),
            (__bridge NSString *)kCTForegroundColorFromContextAttributeName:@YES}];
        auto line=CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)title);
        float length=CTLineGetTypographicBounds(line,NULL,NULL,NULL);
        CGContextSetTextPosition(c,x*w-(length-tracking)*.5,h-1600*y);CTLineDraw(line,c);
        CFRelease(line);CFRelease(font);
    };

    draw(@"For those who taught us to look up.",@"Baskerville-Italic",74,1.6,.5,.385);
    draw(@"13.8   B I L L I O N   Y E A R S",@"AvenirNext-Regular",38,7,.5,.585);
    draw(@"A Journey Home",@"Baskerville",155,4,.5,.71);

    draw(@"IMAGERY   ·   CC BY 4.0",@"AvenirNext-Regular",42,9,.5,1.294);
    draw(@"Milky Way   /   ESO/S. Brunier",@"AvenirNext-Regular",51,1,.5,1.401);
    draw(@"M101   /   Image: European Space Agency & NASA",@"AvenirNext-Regular",51,1,.5,1.467);
    draw(@"Carina   /   NASA, ESA, CSA, and STScI",@"AvenirNext-Regular",51,1,.5,1.533);
    draw(@"Planetary maps   /   Solar System Scope by INOVE",@"AvenirNext-Regular",51,1,.5,1.599);
    draw(@"Adapted through 3D projection, lighting and color grading.",@"Baskerville-Italic",48,1,.5,1.713);
    draw(@"An artistic visualization. Time and distance are compressed.",@"Baskerville-Italic",48,1,.5,1.765);
    CGContextRelease(c);CGColorSpaceRelease(color);
    auto t=makeTex(MTLPixelFormatR8Unorm,w,h,true);[t replaceRegion:MTLRegionMake2D(0,0,w,h) mipmapLevel:0 withBytes:bytes.data() bytesPerRow:w];mipmap(t);return t;
}
// Each piece of text is rasterized once. Runtime cue data supplies placement,
// opacity, and width for the soft local exposure adjustment behind the letters.
struct Cue { float start, stop, baseline, width, side; };
static vector<Cue> cues;
static Texture storyAtlas() {
    NSString *raw=[NSString stringWithContentsOfFile:@"src/story.tsv" encoding:NSUTF8StringEncoding error:nil];
    check(raw!=nil,@"Missing story.tsv");
    NSMutableArray *rows=[NSMutableArray array];
    for(NSString *line in [raw componentsSeparatedByString:@"\n"]){
        if(!line.length||[line hasPrefix:@"#"]) continue;
        NSArray *r=[line componentsSeparatedByString:@"\t"];
        check(r.count==6||r.count==7,line);
        [rows addObject:r];
    }
    int w=3840,h=int(rows.count)*320;
    check(h>0 && h<=16384,@"Invalid story length");
    vector<uint8_t> rawPixels(w*h);
    auto gs=CGColorSpaceCreateDeviceGray();
    auto ctx=CGBitmapContextCreate(rawPixels.data(),w,h,8,w,gs,kCGImageAlphaNone);
    CGContextSetGrayFillColor(ctx,1,1);
    for(NSArray *r in rows){
        bool right=[r[2] isEqualToString:@"R"];
        float baseline=[r[3] floatValue], start=[r[0] floatValue], stop=[r[1] floatValue];
        check(start<stop && (cues.empty()||cues.back().stop<=start),@"Overlapping cues");
        float width=0;
        for(int j=4;j<r.count;j++){
            bool head=j==4;
            auto font=CTFontCreateWithName(head?CFSTR("AvenirNext-DemiBold"):CFSTR("Baskerville"),head?43:76,NULL);
            NSAttributedString *s=[[NSAttributedString alloc]initWithString:r[j] attributes:@{
                 (__bridge NSString*)kCTFontAttributeName:(__bridge id)font,(__bridge NSString*)kCTKernAttributeName:@(head?8.0:.53),
                 (__bridge NSString*)kCTForegroundColorFromContextAttributeName:@YES}];
            auto l=CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)s);
            float length=CTLineGetTypographicBounds(l,nullptr,nullptr,nullptr);
            check(length<w*.55f,r[j]);width=max(width,length);
            float y=320.f*cues.size()+(head?66.f:(j==5?168.f:256.f));
            CGContextSetTextPosition(ctx,right?w*.94f-length:w*.06f,h-y);
            CTLineDraw(l,ctx);CFRelease(l);CFRelease(font);
        }
        cues.push_back({start,stop,baseline,width/float(w),right?1.f:0.f});
    }
    CGContextRelease(ctx);CGColorSpaceRelease(gs);
    auto t=makeTex(MTLPixelFormatR8Unorm,w,h,true);
    [t replaceRegion:MTLRegionMake2D(0,0,w,h) mipmapLevel:0 withBytes:rawPixels.data() bytesPerRow:w];
    mipmap(t);return t;
}

struct Params { int w,h,shot,other; float sec,u,v,transition,du,dv,index,base,alpha,width,side; };
struct Cut {float start,overlap;};
vector<Cut> cuts;
static Params at(float t){
    int i=0;while(i+2<cuts.size()&&t>=cuts[i+1].start) i++;
    int j=i; float mix=0;
    for(int k=1;k+1<cuts.size();k++) {
        float x=(t-cuts[k].start)/cuts[k].overlap+.5f;
        if(x>0&&x<1){i=k-1;j=k;mix=x*x*(3-2*x);break;}
    }
    auto local=[&](int k){
        float a=cuts[k].start-cuts[k].overlap*.5f;
        return (t-a)/(cuts[k+1].start+cuts[k+1].overlap*.5f-a);
    };
    Params frame={W,H,i,j,t,local(i),local(j),mix,1.f/(cuts[i+1].start-cuts[i].start+.5f*(cuts[i+1].overlap+cuts[i].overlap)),1.f/(cuts[j+1].start-cuts[j].start+.5f*(cuts[j+1].overlap+cuts[j].overlap))};
    for(int n=0;n<cues.size();n++){
        auto &c=cues[n];
        if(t>c.start && t<c.stop){
            float fade=min(.75f,(c.stop-c.start)*.165f);
            float x=min(1.f,min(t-c.start,c.stop-t)/fade);
            frame.index=n;frame.base=c.baseline;frame.alpha=x*x*(3.-2.*x);
            frame.width=c.width;frame.side=c.side;break;
        }
    }
    return frame;
}
int main(int argc,char**argv){@autoreleasepool{
    if(argc!=5){fprintf(stderr,"render HEIGHT FIRST_FRAME FRAME_LIMIT FRAME_STEP\n");return 1;}
    H=atoi(argv[1]);W=H*12/5;int first=atoi(argv[2]),end=atoi(argv[3]),step=atoi(argv[4]);
    check(H%10==0&&H>0&&step>0&&end<=218*fps,@"Invalid range");
    ifstream run("src/timeline.csv"); string row;
    while(getline(run,row)){Cut c; if(sscanf(row.c_str(),"%f,%f",&c.start,&c.overlap)==2)cuts.push_back(c);}
    check(cuts.size()==20,@"Check timeline");
    device=MTLCreateSystemDefaultDevice();queueGPU=[device newCommandQueue];check(queueGPU!=nil,@"Metal unavailable");
    NSError *error=nil;
    int samples = (H>=1600 && step==1)?4:1;
    fprintf(stderr,"%d shutter samples per pixel\n",samples);
    NSMutableString *shader=[NSMutableString stringWithFormat:@"#define SAMPLES %d\n",samples];
    for(NSString *name in @[@"common",@"cosmos",@"worlds",@"sun",@"canyon",@"tempest",@"expose"]){
        NSString *part=[NSString stringWithContentsOfFile:[NSString stringWithFormat:@"src/%@.metal",name] encoding:NSUTF8StringEncoding error:&error];
        check(part!=nil,error.description);[shader appendFormat:@"\n#line 1 \"%@.metal\"\n%@\n",name,part];
    }
    auto lib=[device newLibraryWithSource:shader options:nil error:&error];check(lib!=nil,error.description);
    auto pipeline=[&](NSString *name){
        NSError *err=nil; auto p=[device newComputePipelineStateWithFunction:[lib newFunctionWithName:name] error:&err];
        check(p!=nil,err.description);return p;
    };
    auto render=pipeline(@"renderFrame"), finish=pipeline(@"develop");
    NSArray *files=@[@"maps/earth.jpg",@"maps/clouds.jpg",@"maps/night.jpg",@"maps/specular.tif",@"maps/moon.jpg",
        @"maps/mercury.jpg",@"maps/venus.jpg",@"maps/mars.jpg",@"maps/jupiter.jpg",@"maps/saturn.jpg",
        @"maps/ring.png",@"maps/uranus.jpg",@"maps/neptune.jpg",@"maps/sun.jpg",
        @"sky/galaxy.jpg",@"sky/carina.jpg",@"sky/milkyway.jpg"];
    NSMutableArray *maps=[NSMutableArray array];
    for(NSString *name in files){@autoreleasepool{
        int cap=H<600?3072:8192;
        NSString *path=[@"assets/" stringByAppendingString:name]; [maps addObject:loadPhoto(path,cap)];
    }}
    auto volume=noiseVolume(), atlas=typeAtlas(), story=storyAtlas();
    auto hdr=makeTex(MTLPixelFormatRGBA16Float,W,H,true,true);
    constexpr int slots=3;id<MTLBuffer> buffers[slots]; id<MTLCommandBuffer> jobs[slots]={};
    int size=W*H*3; for(int i=0;i<slots;i++)buffers[i]=[device newBufferWithLength:size options:MTLResourceStorageModeShared];
    auto flush=[&](int slot){
        auto job=jobs[slot]; if(job==nil)return;
        [job waitUntilCompleted];check(!job.error,job.error.description);
        if(fwrite(buffers[slot].contents,1,size,stdout)!=size)exit(2);
        jobs[slot]=nil;
    };
    int n=0; auto clock=chrono::steady_clock::now();
    for(int frame=first;frame<end;frame+=step){@autoreleasepool{
        int slot=n%slots;flush(slot);
        Params p=at((frame+.5f)/fps); auto cb=[queueGPU commandBuffer];
        auto e=[cb computeCommandEncoder];[e setComputePipelineState:render]; [e setBytes:&p length:sizeof(p) atIndex:0];
        [e setTexture:hdr atIndex:0];[e setTexture:volume atIndex:1];
        for(int i=0;i<maps.count;i++) [e setTexture:maps[i] atIndex:i+2];
        [e dispatchThreads:MTLSizeMake(W,H,1) threadsPerThreadgroup:MTLSizeMake(8,8,1)];[e endEncoding];
        auto b=[cb blitCommandEncoder];[b generateMipmapsForTexture:hdr];[b endEncoding];
        e=[cb computeCommandEncoder];[e setComputePipelineState:finish];[e setBytes:&p length:sizeof(p) atIndex:0];
        [e setBuffer:buffers[slot] offset:0 atIndex:1];[e setTexture:hdr atIndex:0];[e setTexture:atlas atIndex:1];[e setTexture:story atIndex:2];
        [e dispatchThreads:MTLSizeMake(W/2,H/2,1) threadsPerThreadgroup:MTLSizeMake(8,8,1)]; [e endEncoding];
        [cb commit];jobs[slot]=cb; n++;
        if(n%48==0||step>1)fprintf(stderr,"frame %d  t=%.2f  %.2f fps\n",frame,p.sec,n/chrono::duration<double>(chrono::steady_clock::now()-clock).count());
    }}
    for(int i=0;i<slots;i++)flush((n+i)%slots);
    fprintf(stderr,"%d frames in %.2f s\n",n,chrono::duration<double>(chrono::steady_clock::now()-clock).count());
}}
