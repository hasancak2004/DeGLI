# Sigmoid Fonksiyonu Donanım Uygulaması

## A)Sigmoid Fonksiyonu
$$
σ = \frac{1}{1+e^{-x}} = \frac{e^x}{e^x+1}
$$

## B)Sigmoid Fonksiyonu DeGLI'de Nerede Kullanılıyor?
Sigmoid Fonksiyonu (σ); kompleks sayıların genliği (|**C**|) ve gerçek konvolusyon filtresi (**W<sub>R</sub>**) kullanılarak kapı fonksiyonun oluşturulmasında kullanılıyor.

## C)Neden Donanımsal Olarak Maliyetli?
1) *e*'yi kullanmak için Taylor veya McLaurin seri açılımları gerekiyor.
2) Bölme işlemi maliyetli.
3) Floating Point matematiği

## D)Maliyeti Düşürmek için Kullanılabilecek Yöntemler
   ### 1) Lineer Sigmoid 
   Sigmoidin kıvrımları basitleştirilerek doğrusal bir fonksiyona çevrilir. 


$$
f(x) = \begin{cases}
0 & \text{eğer } x \le -2.5 \\
0.2x + 0.5 & \text{eğer } -2.5 < x < 2.5 \\
1 & \text{eğer } x \ge 2.5
\end{cases}
$$

<ins>**Artıları:**</ins>  
   0 RAM ve DSP maliyeti.  
  <ins>**Eksileri:**</ins>  
   Phase Reconstruction için fazla basit ve yetersiz.
   ### 2) Simetrik Look-Up Table(LUT)
   Sigmoid fonksiyonu (0,0.5) noktasına göre simetriktir, sadece pozitif taraf için bir bir LUT yeterlidir.     
   ***(f(-x) = 1 - f(x))***  
Uygulama Adımları:  
**I)** x'in MSB'ine bakılarak işaret belirlenir.  
**II)** Eğer x negatif ise 2's complement ile pozitife çevrilir |x|.  
**III)** Ayrık şekilde girilmiş sigmoid değerlerini içeren Block RAM'den |x|'in bitlerinin karşılık geldiği adresteki değer bulunur.  
**IV)** x pozitif ise BRAM'den gelen değer direkt iletilir; negatif ise 1'den çıkarılarak iletilir.  

<ins>**Artıları:**</ins>  
1 adet BRAM ve 1 adet çıkarıcı, gecikme BRAM okuma hızına bağlı genellikle 1-2 cc.

<ins>**Eksileri:**</ins>  
eğer x örneklenen sigmoid değerlere karşılık gelmesi gerekir.
   
   ### 3) Lineer İnterpolasyonlu LUT (Hibrid)  
   Sigmoid'in belirli değerleri örneklenir. Girilen x değerin örneklenen 2 komşuya uzaklığına göre ağırlıkları hesaplanır ve buna göre çıktı verilir.  
   Uygulama Adımları:   
   **I)** Simetrik LUT'un ilk adımları uygulanır.
   **II)** x ortadan ikiye bölünür, ilk kısımdaki yüksek değerli bitler tablodaki ayrık konumlara karşılık gelir.
   **III)** ikinci kısımdaki düşük değerli artan(residual) bitler ise birim  interpolasyon adım faktörünü (dx) verir.
   **IV)** ikili bellek okumasi . . . 
   
