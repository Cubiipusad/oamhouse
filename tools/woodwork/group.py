"""Build the complete timber group at 1:1. The working faces of the block
are prepared separately so the central portrait and all the companions can
be inspected or adjusted independently in the resulting Blender project.
"""
import numpy as np
import representative,block,fall,hollow,pair,humour
from atelier import Body,fuse,join,unit,clamp,smooth,gauss,bell,METRE


def carving():
    forms=block.masses()+representative.centre()+pair.pair()+humour.humour()+fall.fall()+hollow.recess()
    # radius of blend at intersections, edge break angle, joint fairing passes
    passes={
       '01':(2.1,25,7),'02':(2.2,23,7),'03':(.24,19,3),'04':(2.4,23,8),
       '21':(.68,30,7),'22':(1.79,27,8),'23':(3.81,26,9),'24':(.72,28,7),
       '25':(2.62,26,8),'31':(.77,32,9),'30':(1.31,20,8),'32':(2.07,27,9),
       '40':(3.6,24,9),'41':(2.85,28,9),'42':(.46,28,7),'43':(.91,30,8),
       '51':(1.39,24,8),'53':(1.77,28,9),'55':(.71,25,7)
    }
    output=[]
    for b in forms:
        key=b.name[:2]
        carved=fuse(b.name,[b],*passes[key]) if key in passes else b
        output.append(carved)
    return output


if __name__=='__main__':
    import study
    study.run(carving())
