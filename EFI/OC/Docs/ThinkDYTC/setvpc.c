// setvpc KEY STRINGVALUE : set a property on the ThinkVPC service
#include <IOKit/IOKitLib.h>
#include <CoreFoundation/CoreFoundation.h>
#include <stdio.h>
int main(int c,char**v){
  io_service_t s=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("ThinkVPC"));
  if(!s){puts("no ThinkVPC");return 1;}
  CFStringRef k=CFStringCreateWithCString(0,v[1],kCFStringEncodingUTF8), val=CFStringCreateWithCString(0,v[2],kCFStringEncodingUTF8);
  CFDictionaryRef d=CFDictionaryCreate(0,(const void**)&k,(const void**)&val,1,&kCFTypeDictionaryKeyCallBacks,&kCFTypeDictionaryValueCallBacks);
  kern_return_t r=IORegistryEntrySetCFProperties(s,d); printf("result 0x%x\n",r); return r!=0; }
