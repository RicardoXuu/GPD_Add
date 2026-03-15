gp_circos <- function( data, track.margin = c(0.22,0.22), text.adj = c(-0.1,0.5), zero.adj= c(1,.5),max.adj=c(1,0.4), legend.adj = 0.3 ){
	require(circlize)
	circos.clear()
	circos.par(start.degree=90)
	circos.initialize(letters[1],xlim = c(0,dim(data)[1] + 0.5))
	circos.track(ylim = c(0, max(data$value)/2),bg.border="white",track.index=1, track.margin=track.margin,panel.fun = function(x, y) { circos.barplot(-data$value,c(0:(dim(data)[1] - 1)))})
	circos.text(c(0:(dim(data)[1] - 1)),0,data$id,facing="clockwise",adj=text.adj,niceFacing=T)
	circos.text(dim(data)[1] + legend.adj,0,0,facing="downward",adj=zero.adj,niceFacing=T,cex=1)
	circos.text(dim(data)[1] + legend.adj,-max(data$value),max(data$value),facing="downward",adj=max.adj,niceFacing=T,cex=1)
}


gp_circos <- function( data, title ="", cell_type = "", cell.type.y = -0.16, track.height=0.3, track.margin = c(0.15,0.15), text.adj = c(-0.06,0.5), cex = 1.9, networks = 1 ){
	require(circlize)
	circos.clear()
	circos.par(start.degree=90,track.height= track.height,circle.margin=.5)
	circos.initialize(letters[1],xlim = c(0,dim(data)[1] + 1.05))
	circos.track(ylim = c(-max(max(data$value),networks),0),bg.border="white",track.margin = track.margin, track.index=1,panel.fun = function(x, y) { circos.barplot(-data$value,c(1:(dim(data)[1]))+.02)})
	circos.lines(c(-.1,dim(data)[1] + 0.52),c(0.0,0.0))
	circos.text(c(1:(dim(data)[1]))+.02,0,data$id,facing="clockwise",adj=text.adj,niceFacing=T,cex=cex)
	circos.yaxis("left", at = c(0,floor(-max(max(data$value),networks)/2),-max(max(data$value),networks)),labels=c(0,"",max(max(data$value),networks)))
	circos.text(0,0,"Counts",facing="clockwise",adj=c(-0.1,.2),niceFacing=T,cex=cex/1.1,font=2)
	#circos.text(0,0,"# of",facing="clockwise",adj=c(-.9,-.5),niceFacing=T,cex=cex*.9,font=2)
	#circos.text(0,0,"Networks",facing="clockwise",adj=c(-0.1,.7),niceFacing=T,cex=cex*.9,font=2)
	if( nchar(title) > 1 & cell_type != ""){
		text(0,0.16,title,cex=cex)
		text(0,0,'hub genes',cex=cex)
		text(0,cell.type.y,cell_type,cex=cex,font=2)
	}else if( nchar(title) > 1){
		text(0,0.05,title,cex=cex,font=2)
		text(0,-0.15,'hub genes',cex=cex)
	}else if( cell_type != "" ){
		text(0,0,cell_type,cex=cex)
	}
}


	
