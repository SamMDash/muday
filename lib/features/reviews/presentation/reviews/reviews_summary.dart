import 'package:flutter/material.dart';
import 'package:zemen/core/design/app_design_system.dart';
class ReviewsSummary extends StatelessWidget {
  final double rating; final int reviewCount; final VoidCallback onWriteReviewPressed; final bool compact;
  const ReviewsSummary({super.key, required this.rating, required this.reviewCount, required this.onWriteReviewPressed, this.compact = false});
  @override Widget build(BuildContext context) {
    final scoreStyle=(compact?AppDesignSystem.titleLarge:AppDesignSystem.headlineMedium).copyWith(fontWeight:FontWeight.w800,color:AppDesignSystem.heading,height:1);
    final countLabel='${reviewCount}${reviewCount == 1 ? ' review' : ' reviews'}';
    return Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
      Text(rating>0?rating.toStringAsFixed(1):'—',style:scoreStyle),
      const SizedBox(width:10),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:List.generate(5,(i)=>Icon(i<rating.round()?Icons.star_rounded:Icons.star_outline_rounded,color:const Color(0xFFE0A33C),size:compact?15:17))),
        const SizedBox(height:3),
        Text(reviewCount==0?'Be the first to review':countLabel,style:AppDesignSystem.bodySmall.copyWith(color:AppDesignSystem.onSurfaceVariant)),
      ])),
      TextButton.icon(onPressed:onWriteReviewPressed,icon:const Icon(Icons.edit_outlined,size:16),label:const Text('Write review'),style:TextButton.styleFrom(foregroundColor:AppDesignSystem.primary,padding:const EdgeInsets.symmetric(horizontal:4,vertical:6),textStyle:AppDesignSystem.labelSmall.copyWith(fontWeight:FontWeight.w700))),
    ]);
  }
}
