#!/usr/bin/env bb
;; vim: ft=clojure

(require '[babashka.process :refer [process pipeline pb]])


(defn get-file-size [file-path]
  (-> file-path slurp count))

(defn get-compression-ratio [file-1 file-2]
  (let [file-1-size (get-file-size file-1)
        file-2-size (get-file-size file-2)
        compressed-size (-> (pipeline (pb ['cat
                                           (.getAbsolutePath file-1)
                                           (.getAbsolutePath file-2)
                                           ])
                                      (pb ['cat])
                                      (pb '[bzip2 "-c"])
                                      (pb '[wc "-c"] {:out :string}))
                          last
                          :out
                          slurp
                          str/trim
                          Integer/parseInt)]
    (float (/ compressed-size (+ file-1-size file-2-size)))))


(def $files (->> *command-line-args*
                 (map #(io/file %))
                 (filter #(.exists %))))

(let [indexes (range (count $files))
      header (concat ["j\\i"] indexes)]

  (let [rows (loop [rows []
                    remain indexes]
               (if-not (seq remain)
                 rows
                 (let [base-index (first remain)
                       base-file (nth $files base-index)
                       base-compression-ratio (get-compression-ratio base-file base-file)]
                   (recur (conj rows
                                (concat (->> (range 0 base-index)
                                             (map (fn [skipped-index]
                                                    "")))
                                        (->> (range base-index (count $files))
                                             (map (fn [comp-index]
                                                    (if (= base-index comp-index)
                                                      "_"
                                                      (let [comp-file (nth $files comp-index)
                                                            compression-ratio (get-compression-ratio base-file comp-file)]
                                                        (format "%.2f"
                                                                (/
                                                                  base-compression-ratio
                                                                  compression-ratio
                                                                  ))))
                                                    )))))
                          (rest remain)))))]

    (println (->> header
                  (interpose "\t")
                  (apply str)))

    (->> rows
         (map-indexed
           (fn [i row]
             (println (apply str i "\t"
                             (interpose "\t" row)))))
         (doall))
    )
  )

(->> $files
     (map-indexed
       (fn [i file]
         (format "%d %s" i (.getName file))))
     (interpose "\n")
     (apply str)
     (println))
